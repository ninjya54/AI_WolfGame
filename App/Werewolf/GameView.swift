import SwiftUI
import WerewolfCore

struct GameView: View {
    let session: GameSession
    let quit: () -> Void
    @State private var showsRequest = false
    @State private var showsLog = false
    @State private var confirmsQuit = false

    var body: some View {
        VStack(spacing: 0) {
            if let state = session.shown, state.events.isEmpty {
                header
                IntroView(state: state)
                controls(state)
            } else if let state = session.shown {
                header
                CastStrip(state: state)
                StageView(state: state).frame(maxHeight: 420)
                message(state)
                controls(state)
            } else {
                ProgressView()
            }
        }
        .sheet(isPresented: $showsRequest) {
            if let request = session.openRequest {
                RequestSheet(request: request) { answer in
                    showsRequest = false
                    session.reply(answer)
                }
            }
        }
        .sheet(isPresented: $showsLog) { if let state = session.shown { LogSheet(state: state, divined: session.divined) } }
        .confirmationDialog("このゲームをやめますか？", isPresented: $confirmsQuit, titleVisibility: .visible) {
            Button("やめる", role: .destructive, action: quit)
        }
    }

    private var header: some View {
        HStack {
            if session.shown?.events.isEmpty == true {
                // まだ始まっていないので、確認せずに戻る
                Button("タイトルへ", action: quit).accessibilityIdentifier("back")
            } else {
                Button("やめる", systemImage: "xmark") { confirmsQuit = true }.labelStyle(.iconOnly)
            }
            Spacer()
            Text("あなたは\(session.role?.rawValue ?? "")").font(.subheadline.weight(.bold)).accessibilityIdentifier("role")
            Spacer()
            Button("記録", systemImage: "list.bullet") { showsLog = true }.labelStyle(.iconOnly)
        }
        .buttonStyle(SubButton()).padding(.horizontal, 12).padding(.vertical, 4)
    }

    private func message(_ state: GameState) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                let line = Line(state: state)
                Text(line.speaker).font(.subheadline.weight(.black)).foregroundStyle(Palette.deep)
                    .padding(.horizontal, 14).padding(.vertical, 2).background(line.color, in: .capsule)
                Text(line.text).font(.title3.weight(.medium)).accessibilityIdentifier("line")
                if let fact = line.fact {
                    Text(fact).font(.subheadline.weight(.bold)).foregroundStyle(Palette.deep)
                        .padding(.horizontal, 12).padding(.vertical, 6).background(Palette.ink, in: .rect(cornerRadius: 10))
                }
                if let error = session.error { Text(error).foregroundStyle(Color(0xFFB27A)) }
                if session.isAIDown {
                    Text("AIがうまく動かないため、決まった文で続けています。").font(.footnote).foregroundStyle(Color(0xFFB27A))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(18)
        }
        .frame(maxHeight: .infinity)
        .background(Palette.deep)
    }

    @ViewBuilder private func controls(_ state: GameState) -> some View {
        Group {
            if case .ended = state.events.last {
                Button("タイトルに戻る", action: quit).accessibilityIdentifier("finish")
            } else if let request = session.openRequest {
                Button(request.title) { showsRequest = true }.accessibilityIdentifier("ask")
            } else if session.isWaiting {
                Button {} label: { HStack { ProgressView().tint(Palette.deep); Text("考えています") } }.disabled(true)
            } else {
                Button(state.events.isEmpty ? "話し合いを始める" : "次へ") { session.next() }.accessibilityIdentifier("next")
            }
        }
        .buttonStyle(MainButton()).padding(14).background(Palette.deep)
    }
}

/// 場面を説明する文
private struct Line {
    let speaker: String
    let color: Color
    let text: String
    /// AI の言い方に関係なく正しい、占い結果の表示
    var fact: String?

    init(state: GameState) {
        if case .speech(let id, let move, let text) = state.events.last {
            let player = state.players.first { $0.id == id } ?? state.players[0]
            speaker = "\(player.name)（\(move.mood(of: player).label)）"
            color = Look.color(of: id)
            self.text = text
            if case .testify(let clue) = move { fact = "\(player.name)の証言：\(SpeechPrompt.text(of: clue, in: state))" }
            if case .divination(let result, _) = move {
                fact = "\(player.name)の主張：\(state.name(result.target))は\(result.isWolf ? "人狼" : "人狼ではない")"
            }
            return
        }
        speaker = "司会"
        color = Palette.ink
        let role = state.roles[GameSession.playerID] ?? .villager
        if case .ended(let team) = state.events.last {
            text = "\(team == .village ? "村人" : "人狼")チームの勝ちです。" + (role.team == team ? "あなたの勝ち！" : "あなたの負け…")
        } else {
            let log = SpeechPrompt.log(state).last?.replacingOccurrences(of: "【司会】", with: "")
            text = log ?? ""
        }
    }
}

extension Role {
    var team: Team { self == .werewolf || self == .possessed ? .werewolf : .village }

    var guide: String {
        switch self {
        case .villager: "話を聞いて、誰が人狼かを見つけてください。"
        case .seer: "毎晩1人を占い、人狼かどうかを知ることができます。"
        case .werewolf: "正体を隠し、閉じ込められないように話してください。毎晩1人を襲います。"
        case .possessed: "人間ですが、人狼が勝つとあなたの勝ちです。誰が人狼かは知りません。占い師のふりをして村を混乱させましょう。"
        }
    }
}

private struct CastStrip: View {
    let state: GameState

    var body: some View {
        let speaker: Int? = if case .speech(let id, _, _) = state.events.last { id } else { nil }
        let claimants = state.claims.map(\.player)
        HStack(alignment: .top, spacing: 4) {
            ForEach(state.players) { player in
                let isOut = !state.alive.contains(player.id)
                let isSpeaking = player.id == speaker
                VStack(spacing: 2) {
                    FigureView(player: player).frame(width: 60).offset(y: 5).frame(width: 46, height: 46)
                        .background(Look.color(of: player.id)).clipShape(.circle)
                        .grayscale(isOut ? 1 : 0).opacity(isOut ? 0.4 : 1)
                        .overlay {
                            if isOut {
                                Path(vector: "M8 8L38 38M38 8L8 38")
                                    .stroke(Color(0xF0202E), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            }
                        }
                    Text(player.name).font(.caption.weight(isSpeaking ? .black : .medium))
                    Text(isOut ? "脱落" : claimants.contains(player.id) ? "占い師？" : state.scenario.part(of: player.id).title).font(.caption2)
                }
                .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 3)
                .foregroundStyle(isSpeaking ? Palette.deep : Palette.soft)
                .frame(maxWidth: .infinity).padding(.vertical, 5)
                .background(isSpeaking ? Look.color(of: player.id) : .clear, in: .rect(cornerRadius: 14))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 8).padding(.bottom, 6)
    }
}

private struct LogSheet: View {
    let state: GameState
    let divined: [Divination]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("事件と登場人物") {
                    NavigationLink("もう一度読む") { IntroView(state: state).background(Palette.background).navigationTitle("事件と登場人物") }
                }
                if !divined.isEmpty {
                    Section("あなたの占い結果") {
                        ForEach(divined, id: \.target) { Text("\(state.name($0.target))：\($0.isWolf ? "人狼" : "人狼ではない")") }
                    }
                }
                Section("これまでの話し合い") {
                    ForEach(Array(SpeechPrompt.log(state).enumerated()), id: \.offset) { Text($0.element) }
                }
            }
            .navigationTitle("記録").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() } }
        }
    }
}
