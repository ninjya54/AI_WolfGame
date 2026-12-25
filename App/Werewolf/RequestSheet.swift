import SwiftUI
import WerewolfCore

extension GameSession.Request {
    var title: String {
        switch self {
        case .act: "あなたの番です"
        case .vote: "投票する"
        case .night(let state, _): state.roles[GameSession.playerID] == .seer ? "占う相手を選ぶ" : "襲う相手を選ぶ"
        }
    }
}

struct RequestSheet: View {
    let request: GameSession.Request
    let reply: (GameSession.Answer) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(request.title).font(.title2.weight(.black))
                switch request {
                case .act(let state, let options): ActForm(state: state, options: options, reply: reply)
                case .vote(let state):
                    TargetForm(
                        state: state, candidates: state.alive.filter { $0 != GameSession.playerID }, action: "投票する",
                        revealsTeam: false, reply: reply)
                case .night(let state, let candidates):
                    let isSeer = state.roles[GameSession.playerID] == .seer
                    TargetForm(state: state, candidates: candidates, action: isSeer ? "占う" : "襲う", revealsTeam: isSeer, reply: reply)
                }
            }
            .padding(20)
        }
        .foregroundStyle(Palette.ink).fontDesign(.rounded)
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.background)
        .preferredColorScheme(.dark)
    }
}

private struct TargetPicker: View {
    let state: GameState
    let candidates: [Int]
    @Binding var selection: Int?

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
            ForEach(candidates, id: \.self) { id in
                Button { selection = id } label: {
                    VStack(spacing: 0) {
                        FigureView(id: id).padding(.top, 6).padding(.horizontal, 6)
                        Text(state.name(id)).font(.caption.weight(.bold)).foregroundStyle(Palette.deep).lineLimit(1)
                            .minimumScaleFactor(0.6).frame(maxWidth: .infinity).padding(.vertical, 4).background(Look.of(id).color)
                    }
                    .background(Palette.button)
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay { if selection == id { RoundedRectangle(cornerRadius: 14).stroke(Palette.ink, lineWidth: 4) } }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(state.name(id))
                .accessibilityAddTraits(selection == id ? .isSelected : [])
                .accessibilityIdentifier("target")
            }
        }
    }
}

private struct TargetForm: View {
    let state: GameState
    let candidates: [Int]
    let action: String
    /// 占い：決めたら、その場で結果を見せる
    let revealsTeam: Bool
    let reply: (GameSession.Answer) -> Void
    @State private var target: Int?
    @State private var isRevealed = false

    var body: some View {
        if isRevealed, let target {
            let isWolf = state.roles[target] == .werewolf
            HStack(spacing: 16) {
                FigureView(id: target).frame(width: 110)
                Text("\(state.name(target))は\(isWolf ? "人狼です" : "人狼ではありません")").font(.title3.weight(.bold))
            }
            Button("わかった") { reply(.target(target)) }.buttonStyle(MainButton()).accessibilityIdentifier("submit")
                .interactiveDismissDisabled()
        } else {
            TargetPicker(state: state, candidates: candidates, selection: $target)
            Button(action) {
                guard let target else { return }
                if revealsTeam { isRevealed = true } else { reply(.target(target)) }
            }
            .buttonStyle(MainButton()).disabled(target == nil).accessibilityIdentifier("submit")
        }
    }
}

private struct ActForm: View {
    let state: GameState
    let options: [Move]
    let reply: (GameSession.Answer) -> Void
    @State private var label: String?
    @State private var target: Int?
    @State private var saysWolf = false
    @State private var text = ""

    private var labels: [String] { options.map(\.label).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }
    private var candidates: [Move] { options.filter { $0.label == label } }
    private var targets: [Int] { candidates.compactMap(\.target).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }
    /// 本物の占い師は、占った結果しか言えない
    private var isLie: Bool {
        switch label {
        case "占い": state.roles[GameSession.playerID] != .seer
        case "証言": candidates.count > 1
        default: false
        }
    }

    private var move: Move? {
        if candidates.count == 1 { return candidates[0] }
        return candidates.first { option in
            guard option.target == target else { return false }
            if isLie, case .divination(let result, _) = option { return result.isWolf == saysWolf }
            if isLie, case .testify(let clue) = option { return clue.isSuspicious == saysWolf }
            return true
        }
    }

    /// 村人と占い師が、本当に見たこと
    private var sighting: String? {
        let clues = options.compactMap { if case .testify(let clue) = $0 { clue } else { nil } }
        return clues.count == 1 ? SpeechPrompt.text(of: clues[0], in: state) : nil
    }

    var body: some View {
        if let sighting {
            Text("あなたが見たこと：\(sighting)").font(.subheadline.weight(.bold)).foregroundStyle(Palette.deep)
                .padding(.horizontal, 12).padding(.vertical, 8).background(Palette.ink, in: .rect(cornerRadius: 10))
        }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
            ForEach(labels, id: \.self) { item in
                Button(item == "占い" ? "占い結果" : item) {
                    label = item
                    target = nil
                }
                .buttonStyle(SubButton(isSelected: label == item)).accessibilityIdentifier("kind")
            }
        }
        if candidates.count > 1 {
            if isLie {
                Text(label == "証言" ? "見てもいないことを、見たと言います。" : "占い師のふりをして、嘘の結果を言います。").font(.footnote).foregroundStyle(Palette.soft)
                Picker("結果", selection: $saysWolf) {
                    Text(label == "証言" ? "怪しくない" : "人狼ではない").tag(false)
                    Text(label == "証言" ? "怪しい" : "人狼").tag(true)
                }
                .pickerStyle(.segmented)
            }
            TargetPicker(state: state, candidates: targets, selection: $target)
        }
        if let move, let me = state.players.first(where: { $0.id == GameSession.playerID }) {
            VStack(alignment: .leading, spacing: 6) {
                Text(SpeechPrompt.fallback(state, speaker: me, move: move)).font(.headline)
                TextField("続けてひとこと（書かなくてもよい）", text: $text, axis: .vertical).textFieldStyle(PlainField())
                Text("\(GameSession.textLimit)文字まで。AIの判断に影響するのは、上で選んだ内容だけです。")
                    .font(.footnote).foregroundStyle(Palette.soft)
            }
        }
        Button("発言する") {
            guard let move else { return }
            reply(.speak(move, HumanSeat.cleaned(text, limit: GameSession.textLimit)))
        }
        .buttonStyle(MainButton()).disabled(move == nil).accessibilityIdentifier("submit")
        Button("黙って聞く") { reply(.pass) }.buttonStyle(SubButton()).accessibilityIdentifier("pass")
    }
}
