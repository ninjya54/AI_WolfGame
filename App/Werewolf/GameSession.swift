import Foundation
import Observation
import WerewolfCore
import os

/// 1 試合。進行は先に進めてためておき、画面は「次へ」で 1 つずつ見せる（読んでいる間に次のセリフができる）
@Observable
final class GameSession {
    /// 人間に決めてもらうこと
    enum Request {
        case act(GameState, [Move])
        case vote(GameState)
        case night(GameState, [Int])
    }

    enum Answer {
        case pass
        case speak(Move, String)
        case target(Int)
    }

    static let playerID = 5
    static let nameLimit = 8
    static let textLimit = 60
    private static let logger = Logger(subsystem: "com.utsugumi.aiwerewolf", category: "game")

    private static let lastScenarioKey = "lastScenario"
    private static let lastCastKey = "lastCast"

    /// 画面に出している場面
    private(set) var shown: GameState?
    private var pending: [GameState] = []
    private var request: Request?
    /// 「次へ」を押したが、まだ次の場面ができていない
    private(set) var isWaiting = true
    private(set) var divined: [Divination] = []
    private(set) var fixedLines = 0
    /// AI が動かず、定型文で続けている
    private(set) var isAIDown = false
    private(set) var error: String?

    @ObservationIgnored private var answer: CheckedContinuation<Answer, any Error>?
    @ObservationIgnored private var game: Task<Void, Never>?

    /// たまった場面を見終えたときだけ、頼みごとを見せる
    var openRequest: Request? { pending.isEmpty ? request : nil }
    var role: Role? { shown?.roles[Self.playerID] }

    init(playerName: String, model: ModelStore) {
        let me = Player(id: Self.playerID, name: Self.validName(playerName) ?? "ハル", persona: "")
        // 前回と同じ舞台を続けて出さない
        let last = UserDefaults.standard.string(forKey: Self.lastScenarioKey)
        let scenario = Scenario.all.filter { $0.id != last }.randomElement() ?? .inn
        UserDefaults.standard.set(scenario.id, forKey: Self.lastScenarioKey)
        // 前回出た人も続けて出さない
        let recent = UserDefaults.standard.array(forKey: Self.lastCastKey) as? [Int] ?? []
        var random = SystemRandomNumberGenerator()
        let cast = Player.cast(for: scenario, guest: me.name, avoiding: Set(recent), using: &random)
        UserDefaults.standard.set(cast.compactMap(\.look), forKey: Self.lastCastKey)
        let runner = GameRunner(scenario: scenario, players: cast + [me], seed: .random(in: .min ... .max))
        game = Task { [weak self] in
            do {
                _ = try await runner.run(
                    human: HumanSeat(
                        id: me.id,
                        act: { [weak self] state, options in
                            guard case .speak(let move, let extra)? = try await self?.ask(.act(state, options)) else { return nil }
                            return (move, SpeechPrompt.fallback(state, speaker: me, move: move) + extra)
                        },
                        vote: { [weak self] state in try await self.orCancel().target(.vote(state)) },
                        night: { [weak self] state, candidates in
                            try await self.orCancel().target(.night(state, candidates))
                        }),
                    onEvent: { [weak self] state in self?.receive(state) },
                    speak: { [weak self] state, speaker, move in
                        try await self.orCancel().speech(state, speaker: speaker, move: move, model: model)
                    })
            } catch is CancellationError {
                // 途中でやめた
            } catch {
                Self.logger.error("Game stopped: \(error, privacy: .public)")
                self?.error = "ゲームを続けられなくなりました。タイトルに戻って、新しく始めてください。"
            }
        }
    }

    /// 使える名前に整える。空なら nil
    static func validName(_ text: String) -> String? {
        let name = HumanSeat.cleaned(text, limit: nameLimit)
        return name.isEmpty ? nil : name
    }

    func next() {
        if pending.isEmpty {
            isWaiting = true
        } else {
            shown = pending.removeFirst()
        }
    }

    func reply(_ value: Answer) {
        guard let continuation = answer else { return }
        if case .night(let state, _) = request, state.roles[Self.playerID] == .seer, case .target(let id) = value {
            divined.append(Divination(target: id, isWolf: state.roles[id] == .werewolf))
        }
        answer = nil
        request = nil
        isWaiting = true
        continuation.resume(returning: value)
    }

    func quit() {
        game?.cancel()
        answer?.resume(throwing: CancellationError())
        answer = nil
    }

    private func receive(_ state: GameState) {
        pending.append(state)
        if isWaiting {
            isWaiting = false
            next()
        }
    }

    private func ask(_ request: Request) async throws -> Answer {
        try Task.checkCancellation()
        self.request = request
        isWaiting = false
        return try await withCheckedThrowingContinuation { answer = $0 }
    }

    private func target(_ request: Request) async throws -> Int {
        guard case .target(let id) = try await ask(request) else { throw CancellationError() }
        return id
    }

    private func speech(_ state: GameState, speaker: Player, move: Move, model: ModelStore) async throws -> String {
        do {
            let written = try await SpeechWriter.write(state, speaker: speaker, move: move) { history, prompt in
                try await model.write(history: history, prompt: prompt)
            }
            isAIDown = false
            if written.isFixed { fixedLines += 1 }
            return written.text
        } catch {
            try Task.checkCancellation()
            Self.logger.error("Using the fixed line: \(error, privacy: .public)")
            isAIDown = true
            fixedLines += 1
            return SpeechPrompt.fallback(state, speaker: speaker, move: move)
        }
    }
}

private extension Optional where Wrapped == GameSession {
    /// 画面が閉じられていたら、試合をやめる
    func orCancel() throws -> GameSession {
        guard let self else { throw CancellationError() }
        return self
    }
}
