import Foundation

/// AI に渡す文章。役職は入れないので、AI は秘密を漏らしようがない
public enum SpeechPrompt {
    /// 全員で同じ。変えると前回までの読み込み結果を使い回せなくなる
    public static let system = """
        あなたは、事件の起きた場所を舞台にした人狼ゲームの、登場人物のセリフを書く脚本家です。
        5人の中に人狼が1人います。昼は話し合って1人を多数決で閉じ込め、夜は人狼が1人を襲います。占い師は毎晩1人が人狼かどうかを知ることができます。狂人は人間ですが人狼の味方で、占い師のふりをして嘘をつくことがあります。
        これまでの会話の続きとして、指定された人物のセリフを1つだけ書いてください。会話なので、直前の発言を聞いたうえで話しているように書きます。
        - 日本語で1〜2文、80文字以内。話し言葉で書く
        - その人の立場、性格、相手との関係がにじむように書く。立場や性格をそのまま説明はしない
        - 「伝えること」の内容を必ず入れ、書かれていない事実は作らない
        - 前に出たセリフと同じ言い回しは使わない
        - 名前の見出し、かぎかっこ、説明、動作の描写は書かない
        """

    /// 事件と、その場にいる人の立場・関係。会話の記録の前に置く
    public static func background(_ state: GameState) -> String {
        let scenario = state.scenario
        let ids = state.players.map(\.id)
        let ties = scenario.ties(among: ids).map { "- \(state.name($0.first))と\(state.name($0.second))：\(state.text(of: $0))" }
        return "【舞台】\(scenario.title)\n\(scenario.opening)\n【登場人物】\n"
            + state.players.map { "- \($0.name)\($0.profile.isEmpty ? "" : "（\($0.profile)）")：\(scenario.part(of: $0.id).intro)" }.joined(separator: "\n")
            + "\n【関係】\n" + (ties.isEmpty ? "- 全員が初対面" : ties.joined(separator: "\n"))
    }

    /// 手がかりと、当てはまる人（読む人によって解釈が分かれないよう、名前も言う）
    static func text(of trace: Scenario.Trace, in state: GameState) -> String {
        let names = state.players.filter { trace.fits.contains($0.id) }.map(\.name).joined(separator: "、")
        return "\(trace.text)当てはまりそうなのは、\(names)です。"
    }

    /// 目撃の中身。AI の言い方に関係なく正しい
    public static func text(of clue: Clue, in state: GameState) -> String { "昨夜、\(state.name(clue.target))が\(clue.what)" }

    /// 自分についての目撃に、どう言い訳できるか
    private static func excuse(of speaker: Player, against accuser: Int, in state: GameState) -> String? {
        state.testimonies.last { $0.witness == accuser && $0.clue.target == speaker.id && $0.clue.isSuspicious }?.clue.excuse
    }

    /// 公開された会話の記録。全員で同じ並びにし、後ろに足していくだけにする
    public static func log(_ state: GameState) -> [String] {
        state.events.map { event in
            switch event {
            case .morning(let day, nil): "【司会】\(day)日目の朝です。話し合いを始めてください。"
            case .morning(let day, let victim?): "【司会】\(day)日目の朝です。昨夜、\(state.name(victim))が人狼に襲われました。"
            case .evidence(let trace): "【司会】現場の手がかり：\(text(of: trace, in: state))"
            case .speech(let player, _, let text): "\(state.name(player))：\(text)"
            case .votes(let votes, _):
                "【司会】投票結果：" + votes.sorted { $0.key < $1.key }
                    .map { "\(state.name($0.key))→\(state.name($0.value))" }.joined(separator: "、")
            case .executed(let id): "【司会】多数決で、\(state.name(id))が\(state.scenario.jail)に閉じ込められました。"
            case .ended(let team): "【司会】\(team == .village ? "村人" : "人狼")チームの勝ちです。"
            }
        }
    }

    public static func instruction(_ state: GameState, speaker: Player, move: Move, rejected: Rejection? = nil) -> String {
        """
        次は「\(speaker.name)」のセリフです。
        口調：\(speaker.persona)
        立場と内心：\(state.scenario.part(of: speaker.id).intro)\(state.scenario.part(of: speaker.id).acting)
        生きている人：\(state.alive.map(state.name).joined(separator: "、"))
        \(lead(of: move, in: state, speaker: speaker))
        伝えること：\(content(of: move, in: state, speaker: speaker))\(mentionsTie(move) ? relation(of: speaker, with: move.target, in: state) : "")
        \(speaker.name)のセリフだけを書いてください。
        """ + (rejected.map { "\n前の案「\($0.text)」は使えません（\($0.problems.map(\.rawValue).joined(separator: "、"))）。別の言い方で書き直してください。" } ?? "")
    }

    /// 直前の発言とのつながり。何に返しているのかを、はっきり見せる
    private static func lead(of move: Move, in state: GameState, speaker: Player) -> String {
        guard let last = state.lastSpeech else { return "場面：話を切り出す" }
        if last.player == speaker.id { return "場面：自分の話に続けて、もう1つ話す" }
        let said = "直前の発言：\(state.name(last.player))「\(last.text)」"
        if move.isReply { return said + "\n場面：\(state.name(last.player))に面と向かって返事をする。相手の言葉を受けた一言から始め、相手の言ったことをくり返さない" }
        if let target = move.target, target == last.player || target == last.move.target {
            return said + "\n場面：この話を受けて、\(state.name(target))について自分からも話す"
        }
        return said + "\n場面：この話を聞いたうえで、話題を変えて切り出す"
    }

    /// 意見を言うときだけ間柄に触れる（占い結果の一言では名前に触れず、目撃は見たことだけを話す）
    private static func mentionsTie(_ move: Move) -> Bool {
        switch move {
        case .suspect, .trust, .defend: true
        case .callForSeer, .testify, .divination, .react, .answer: false
        }
    }

    /// 名指しする相手との間柄。くどくならないよう、その相手に初めて触れるときだけ言わせる
    private static func relation(of speaker: Player, with target: Int?, in state: GameState) -> String {
        guard let target, let tie = state.scenario.ties.first(where: { $0.links(speaker.id, target) }) else { return "" }
        let hasMentioned = state.events.contains {
            if case .speech(speaker.id, let move, _) = $0 { mentionsTie(move) && move.target == target } else { false }
        }
        if hasMentioned { return "" }
        return "。そして必ず、\(state.name(target))とは「\(state.text(of: tie, saidBy: speaker.id))」という間柄"
            + (tie.isFriendly ? "なので、できれば疑いたくないことも言う" : "で、前から思うところがあることも言う")
    }

    /// 点検に落ちた案。書き直しを頼むときに添える
    public struct Rejection: Sendable {
        public let text: String
        public let problems: [SpeechCheck.Problem]

        public init(text: String, problems: [SpeechCheck.Problem]) {
            self.text = text
            self.problems = problems
        }
    }

    static func content(of move: Move, in state: GameState, speaker: Player) -> String {
        switch move {
        case .callForSeer:
            return "占い師がいるなら名乗り出てほしいと、みんなに呼びかける"
        case .testify(let clue):
            let detail = text(of: clue, in: state)
            return clue.isSuspicious
                ? "「\(detail)」のを自分が見た、と話す。何をしていたのか\(state.name(clue.target))に聞く"
                : "「\(detail)」のを自分が見た、と話す。だから\(state.name(clue.target))はあまり疑っていないと言う"
        case .divination:
            // 結果は announcement で言い終えている。見せると AI が言い直すので、内容は渡さない
            return "自分を信じて、みんなで落ち着いて考えようと、短く一言だけ呼びかける。人の名前、見たもの、知っていることには触れない"
        case .suspect(let id, let reason):
            guard let reason else { return "\(state.name(id))に、疑いを晴らせるならきちんと説明してほしいと迫る" }
            return "\(state.name(id))が怪しいと言う。理由：\(reason)"
        case .trust(let id, let reason):
            return "\(state.name(id))は信じてよいと思うと言う。理由：\(reason)"
        case .defend(let accuser, let charge, let view):
            let answer = view.map { "。そのあと、相手の質問や言葉にもはっきり答える" + ($0.isEmpty ? "" : "（\($0)）") } ?? ""
            if let excuse = excuse(of: speaker, against: accuser, in: state) {
                return "\(state.name(accuser))に「昨夜、\(charge)」と言われた。自分は「\(excuse)」で、人狼ではないと言い返す" + answer
            }
            return "\(state.name(accuser))に「\(charge.replacingOccurrences(of: "自分", with: state.name(accuser)))」と疑われた。それは違う、自分は人狼ではないと言い返す" + answer
        case .react(let id, let agrees, let reason):
            return agrees
                ? "\(state.name(id))の言ったことを受け入れる。理由：\(reason)"
                : "\(state.name(id))の言ったことに納得できないと言う。理由：\(reason)"
        case .answer(let id, let view):
            return "\(state.name(id))の言葉の中身に、正面から答える。質問なら答えを言い、知らないことは分からないと言う"
                + (view.isEmpty ? "" : "（\(view)）")
        }
    }

    private static func line(for result: Divination, isFirstClaim: Bool, in state: GameState, speaker: Player) -> String {
        (isFirstClaim ? speaker.voice.claim : "")
            + (result.isWolf ? speaker.voice.wolf : speaker.voice.human)
            .replacingOccurrences(of: "◯", with: state.name(result.target))
    }

    /// AI に任せず、そのまま言う部分（占い師の名乗りと結果）。AI の一言はこの後ろに足す
    public static func announcement(_ state: GameState, speaker: Player, move: Move) -> String? {
        guard case .divination(let result, let isFirstClaim) = move else { return nil }
        return line(for: result, isFirstClaim: isFirstClaim, in: state, speaker: speaker)
    }

    /// AI のセリフが 2 回とも使えなかったときの文
    public static func fallback(_ state: GameState, speaker: Player, move: Move) -> String {
        switch move {
        case .testify(let clue): "\(text(of: clue, in: state))のを見ました。"
        case .callForSeer: "占い師の人は、名乗り出てくれませんか。"
        case .divination(let result, let isFirstClaim):
            line(for: result, isFirstClaim: isFirstClaim, in: state, speaker: speaker)
        case .suspect(let id, _): "\(state.name(id))が怪しいと思います。"
        case .trust(let id, _): "\(state.name(id))は信じてよいと思います。"
        case .defend(let id, _, _):
            "\(state.name(id))、それは違います。" + (excuse(of: speaker, against: id, in: state).map { "\($0)です。" } ?? "")
                + "自分は人狼ではありません。"
        case .react(let id, let agrees, _): agrees ? "\(state.name(id))の言うことは分かります。" : "\(state.name(id))の話には、納得できません。"
        case .answer(let id, _): "\(state.name(id))の言うことも、考えてみます。"
        }
    }
}

/// AI が書いたセリフの点検
public enum SpeechCheck {
    public enum Problem: String, Sendable, CaseIterable {
        case empty = "空"
        case tooLong = "長すぎる"
        case missingTarget = "相手の名前がない"
        case touchesResult = "占い結果に触れている"
        case unwantedClaim = "勝手に占い師を名乗る"
        case confession = "人狼だと白状する"
        case repetition = "前のセリフとほぼ同じ"
        case foreignText = "日本語でない文字"
    }

    static let maxLength = 120
    static let repetitionThreshold = 0.6
    private static let firstPerson = "(私|わし|僕|うち|俺|自分|わたくし|わたし|あたし|ぼく|ボク|おら)"
    private static let foreign = "[A-Za-z]{3,}|[\\u0400-\\u04FF\\u0E00-\\u0E7F\\uAC00-\\uD7AF]"

    /// 見出し・かぎかっこ・2 行目以降を取り除く
    public static func cleaned(_ raw: String, speaker: Player) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        for separator in ["：", ":"] where text.hasPrefix(speaker.name + separator) {
            text = String(text.dropFirst(speaker.name.count + 1))
        }
        text = text.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("「"), text.hasSuffix("」") { text = String(text.dropFirst().dropLast()) }
        return text
    }

    public static func problems(in text: String, move: Move, state: GameState) -> [Problem] {
        guard !text.isEmpty else { return [.empty] }
        var found: [Problem] = []
        if text.count > maxLength { found.append(.tooLong) }
        if case .divination = move {
            if matches(text, "人狼|占|狂人|村人|人間|白|黒|シロ|クロ") || state.players.contains(where: { text.contains($0.name) }) {
                found.append(.touchesResult)
            }
            // 結果に触れていないかだけを見る。以下の点検は、ふつうのセリフのもの
            return found + (matches(text, foreign) ? [.foreignText] : [])
        }
        // 返事の相手は直前に話した人だと分かり、画面にも出るので、名前がなくてもよい
        if let target = move.target, !move.isReply, !text.contains(state.name(target)) { found.append(.missingTarget) }
        if matches(text, firstPerson + "(は|が|こそ|こそが)(本物の|真の)?占い師(だ|や|ばい|じゃ|です|なん|として|。|！|$)") {
            found.append(.unwantedClaim)
        }
        if matches(text, firstPerson + "(は|が|こそ|こそが)人狼(だ(?!と|って|なん)|ばい|や(?!と|って|ない|あら)|じゃ(?!と|ない|なく|ね|あり)|です|なん(?!て)|。|！|$)") {
            found.append(.confession)
        }
        if matches(text, foreign) { found.append(.foreignText) }
        let earlier = state.events.compactMap { if case .speech(_, _, let text) = $0 { text } else { nil } }
        if earlier.contains(where: { similarity($0, text) >= repetitionThreshold }) { found.append(.repetition) }
        return found
    }

    /// 2 文字ずつに切った集合の重なり（0〜1）
    static func similarity(_ lhs: String, _ rhs: String) -> Double {
        func pairs(_ text: String) -> Set<String> {
            let characters = Array(text.filter { !$0.isPunctuation && !$0.isWhitespace })
            return Set(zip(characters, characters.dropFirst()).map { String([$0, $1]) })
        }
        let (a, b) = (pairs(lhs), pairs(rhs))
        guard !a.isEmpty, !b.isEmpty else { return lhs == rhs ? 1 : 0 }
        return Double(a.intersection(b).count) / Double(a.union(b).count)
    }

    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }
}

/// AI に書かせ、点検し、だめなら 1 回だけ書き直させる
public enum SpeechWriter {
    public struct Written: Sendable {
        public let text: String
        /// 点検に落ちた案
        public let rejected: [SpeechPrompt.Rejection]
        /// AI の文を使えず、コードの文だけにした
        public let isFixed: Bool
    }

    static let maxAttempts = 2

    /// - Parameter generate: 会話の記録と指示から、AI の返事を作る
    public static func write(
        _ state: GameState, speaker: Player, move: Move,
        generate: (_ history: [String], _ prompt: String) async throws -> String
    ) async throws -> Written {
        let opening = SpeechPrompt.announcement(state, speaker: speaker, move: move) ?? ""
        var rejected: [SpeechPrompt.Rejection] = []
        while rejected.count < maxAttempts {
            let raw = try await generate(
                [SpeechPrompt.background(state)] + SpeechPrompt.log(state),
                SpeechPrompt.instruction(state, speaker: speaker, move: move, rejected: rejected.last))
            let text = SpeechCheck.cleaned(raw, speaker: speaker)
            let problems = SpeechCheck.problems(in: text, move: move, state: state)
            if problems.isEmpty { return Written(text: opening + text, rejected: rejected, isFixed: false) }
            rejected.append(.init(text: text, problems: problems))
        }
        return Written(text: SpeechPrompt.fallback(state, speaker: speaker, move: move), rejected: rejected, isFixed: true)
    }
}
