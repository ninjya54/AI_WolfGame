#if MEASURE
import Foundation
import UIKit
import os

/// 計測用ビルドだけに入る。自動で続けて遊び、速度・温度・残りメモリを Mac 側の画面に書き出す（どこにも送らない）
enum Measure {
    static let games = 20

    static func log(_ text: String) {
        let info = ProcessInfo.processInfo
        let line = "[M] \(Int(info.systemUptime)) heat=\(info.thermalState.rawValue) freeMB=\(os_proc_available_memory() / 1_000_000) "
            + "battery=\(UIDevice.current.batteryLevel) \(text)\n"
        FileHandle.standardError.write(Data(line.utf8))
    }

    static func run(model: ModelStore, show: (GameSession?) -> Void) async {
        UIDevice.current.isBatteryMonitoringEnabled = true
        var last = ""
        while model.state != .ready {
            UIApplication.shared.isIdleTimerDisabled = true
            if case .missing(let error) = model.state {
                log("download starts \(error ?? "")")
                model.startDownload()
            }
            let now = if case .downloading(let fraction) = model.state { "downloading \(Int(fraction * 20) * 5)%" } else { "\(model.state)" }
            if now != last { log(now) }
            last = now
            guard (try? await Task.sleep(for: .milliseconds(200))) != nil else { return }
        }
        UIApplication.shared.isIdleTimerDisabled = true
        for number in 1 ... games {
            let session = GameSession(playerName: "ハル", model: model)
            show(session)
            log("game \(number) starts")
            while !isOver(session) {
                step(session)
                guard (try? await Task.sleep(for: .milliseconds(50))) != nil else { return }
            }
            log("game \(number) ends role=\(session.role?.rawValue ?? "-") fixed=\(session.fixedLines) aiDown=\(session.isAIDown) error=\(session.error ?? "none")")
            guard (try? await Task.sleep(for: .seconds(2))) != nil else { return }
            session.quit()
            show(nil)
        }
        log("done")
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private static func isOver(_ session: GameSession) -> Bool {
        if session.error != nil { return true }
        if case .ended = session.shown?.events.last { return true }
        return false
    }

    private static func step(_ session: GameSession) {
        switch session.openRequest {
        case .act(_, let moves): session.reply(moves.randomElement().map { .speak($0, "") } ?? .pass)
        case .vote(let state):
            if let id = state.alive.filter({ $0 != GameSession.playerID }).randomElement() { session.reply(.target(id)) }
        case .night(_, let ids): if let id = ids.randomElement() { session.reply(.target(id)) }
        case nil: if !session.isWaiting { session.next() }
        }
    }
}
#endif
