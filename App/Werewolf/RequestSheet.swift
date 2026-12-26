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
        Group {
            switch request {
            case .act(let state, let options): ActForm(title: request.title, state: state, options: options, reply: reply)
            case .vote(let state):
                TargetForm(
                    title: request.title, note: "人狼だと思う人に投票します。いちばん票を集めた人が閉じ込められます。",
                    state: state, candidates: state.alive.filter { $0 != GameSession.playerID }, action: "投票する",
                    revealsTeam: false, reply: reply)
            case .night(let state, let candidates):
                let isSeer = state.roles[GameSession.playerID] == .seer
                TargetForm(
                    title: request.title,
                    note: isSeer ? "選んだ人が人狼かどうか、あなただけにわかります。" : "選んだ人は、次の朝にいなくなります。",
                    state: state, candidates: candidates, action: isSeer ? "占う" : "襲う", revealsTeam: isSeer, reply: reply)
            }
        }
        .foregroundStyle(Palette.ink).fontDesign(.rounded)
        .presentationDetents([.large])
        .presentationBackground(Palette.background)
        .preferredColorScheme(.dark)
    }
}

/// 中身はスクロールし、決めるボタンと「次にすること」はいつも下に見せる
private struct SheetPage<Content: View, Footer: View>: View {
    let title: String
    /// まだ決められないときの案内。nil なら決められる
    let guide: String?
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.title2.weight(.black)).accessibilityAddTraits(.isHeader)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                if let guide {
                    Label(guide, systemImage: "hand.tap").font(.subheadline.weight(.bold)).accessibilityIdentifier("guide")
                }
                footer
            }
            .padding(.horizontal, 20).padding(.vertical, 12).frame(maxWidth: .infinity).background(Palette.deep)
        }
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
                        FigureView(player: state.player(id)).padding(.top, 6).padding(.horizontal, 6)
                        Text(state.name(id)).font(.caption.weight(.bold)).foregroundStyle(Palette.deep).lineLimit(1)
                            .minimumScaleFactor(0.6).frame(maxWidth: .infinity).padding(.vertical, 4).background(Look.color(of: id))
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
    let title: String
    let note: String
    let state: GameState
    let candidates: [Int]
    let action: String
    /// 占い：決めたら、その場で結果を見せる
    let revealsTeam: Bool
    let reply: (GameSession.Answer) -> Void
    @State private var target: Int?
    @State private var isRevealed = false

    var body: some View {
        SheetPage(title: title, guide: target == nil ? "相手を1人選んでください" : nil) {
            if isRevealed, let target {
                HStack(spacing: 16) {
                    FigureView(player: state.player(target)).frame(width: 110)
                    Text("\(state.name(target))は\(state.roles[target] == .werewolf ? "人狼です" : "人狼ではありません")")
                        .font(.title3.weight(.bold))
                }
            } else {
                Text(note).font(.subheadline).foregroundStyle(Palette.soft)
                TargetPicker(state: state, candidates: candidates, selection: $target)
            }
        } footer: {
            Button(isRevealed ? "わかった" : action) {
                guard let target else { return }
                if revealsTeam, !isRevealed { isRevealed = true } else { reply(.target(target)) }
            }
            .buttonStyle(MainButton()).disabled(target == nil).accessibilityIdentifier("submit")
        }
        .interactiveDismissDisabled(isRevealed)
    }
}

private struct ActForm: View {
    let title: String
    let state: GameState
    let options: [Move]
    let reply: (GameSession.Answer) -> Void
    @State private var label: String?
    @State private var target: Int?
    @State private var saysWolf = false
    @State private var text = ""
    @State private var showsHelp = false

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

    private var guide: String? {
        if label == nil { return "上から、することを1つ選んでください" }
        return move == nil ? "相手を1人選んでください" : nil
    }

    private func explanation(of label: String) -> String {
        switch label {
        case "証言": sighting == nil ? "見てもいないことを、見たと言う（嘘）" : "あなたが昨夜見たことを、みんなに話す"
        case "疑う": "怪しいと思う人を1人、名指しする"
        case "信じる": "信じられると思う人を1人、かばう"
        case "言い返す": "疑われたので、自分は人狼ではないと言う"
        case "占い": state.roles[GameSession.playerID] == .seer ? "占い師だと名乗って、占った結果を話す" : "占い師のふりをして、結果を言う（嘘）"
        default: "占い師に、名乗り出てほしいと頼む"
        }
    }

    var body: some View {
        SheetPage(title: title, guide: guide) {
            // 誰の何に返すのかを見ながら選べるようにする
            if case .speech(let id, _, let said) = state.events.last {
                Text("\(Text(state.name(id)).bold().foregroundStyle(Look.color(of: id)))「\(said)」").font(.subheadline).lineLimit(4)
                    .accessibilityIdentifier("said")
            }
            if let sighting {
                Text("あなたが見たこと：\(sighting)").font(.subheadline.weight(.bold)).foregroundStyle(Palette.deep)
                    .padding(.horizontal, 12).padding(.vertical, 8).background(Palette.ink, in: .rect(cornerRadius: 10))
            }
            HStack(spacing: 6) {
                ForEach(labels, id: \.self) { choice($0) }
                help
            }
            if label != nil { details }
        } footer: {
            Button("発言する") {
                guard let move else { return }
                reply(.speak(move, HumanSeat.cleaned(text, limit: GameSession.textLimit)))
            }
            .buttonStyle(MainButton()).disabled(move == nil).accessibilityIdentifier("submit")
            Button("何も言わずに次へ進む") { reply(.pass) }.buttonStyle(SubButton()).accessibilityIdentifier("pass")
        }
    }

    private static let symbols = [
        "証言": "eye.fill", "疑う": "questionmark.circle.fill", "信じる": "heart.fill",
        "言い返す": "exclamationmark.bubble.fill", "占い": "sparkles", "呼びかけ": "megaphone.fill",
    ]

    /// 列の右端の「？」。押したときだけ、今選べる行動の説明を吹き出しで出す
    private var help: some View {
        Button { showsHelp = true } label: {
            Image(systemName: "questionmark").font(.headline.weight(.black)).frame(width: 34, height: 34)
                .overlay { Circle().stroke(Palette.soft, lineWidth: 2) }.frame(minWidth: 44, minHeight: 64).contentShape(.rect)
        }
        .buttonStyle(.plain).foregroundStyle(Palette.soft)
        .accessibilityLabel("行動の説明").accessibilityIdentifier("help")
        .popover(isPresented: $showsHelp, arrowEdge: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(labels, id: \.self) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Label(item, systemImage: Self.symbols[item] ?? "bubble").font(.headline)
                            Text(explanation(of: item)).font(.subheadline)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(18).frame(width: 300, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .foregroundStyle(Palette.deep).fontDesign(.rounded)
            .presentationBackground(Palette.ink)
            .presentationCompactAdaptation(.popover)
        }
    }

    /// 横 1 列に並べる。状況によって 3〜6 個になる
    private func choice(_ item: String) -> some View {
        let isSelected = label == item
        return Button {
            label = item
            target = nil
        } label: {
            VStack(spacing: 4) {
                Image(systemName: Self.symbols[item] ?? "bubble").font(.title3).frame(height: 24).accessibilityHidden(true)
                Text(item).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: 64)
            .background(isSelected ? Palette.ink : Palette.button, in: .rect(cornerRadius: 14))
            .foregroundStyle(isSelected ? Palette.deep : Palette.ink)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("kind")
    }

    /// 行動の列の下に、相手と、実際に言うセリフを出す
    @ViewBuilder private var details: some View {
        if candidates.count > 1 {
            if isLie {
                Picker("言う内容", selection: $saysWolf) {
                    Text(label == "証言" ? "怪しくなかった" : "人狼ではない").tag(false)
                    Text(label == "証言" ? "怪しかった" : "人狼だ").tag(true)
                }
                .pickerStyle(.segmented)
            }
            TargetPicker(state: state, candidates: targets, selection: $target)
        }
        if let move, let me = state.players.first(where: { $0.id == GameSession.playerID }) {
            VStack(alignment: .leading, spacing: 6) {
                Text(isLie ? "あなたのセリフ（嘘）" : "あなたのセリフ").font(.footnote.weight(.bold)).foregroundStyle(Palette.soft)
                Text("「\(SpeechPrompt.fallback(state, speaker: me, move: move))」").font(.headline).accessibilityIdentifier("preview")
                TextField("続けてひとこと（書かなくてもよい）", text: $text, axis: .vertical).textFieldStyle(PlainField())
                Text("\(GameSession.textLimit)文字まで。質問を書くと、相手が答えます。投票などの判断に影響するのは、上で選んだ内容だけです。")
                    .font(.footnote).foregroundStyle(Palette.soft)
            }
        }
    }
}
