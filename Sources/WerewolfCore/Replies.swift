/// 話し合いのやりとり。直前の発言に、誰がどう返すかを決める
extension GameState {
    typealias Speech = (player: Int, move: Move, text: String)

    var lastSpeech: Speech? {
        guard case .speech(let player, let move, let text) = events.last else { return nil }
        return (player, move, text)
    }

    /// `witness` と同じ日に、同じ人について逆のことを見たと言った人
    func contradicts(_ clue: Clue, by witness: Int) -> Int? {
        testimonies.last {
            $0.day == day && $0.witness != witness && $0.clue.target == clue.target && $0.clue.isSuspicious != clue.isSuspicious
        }?.witness
    }

    /// 直前の発言に返事をする AI。話しかけられた本人をいちばんに選ぶ
    /// - Parameters:
    ///   - seers: 占い結果をまだ言っていない人（名乗りや呼びかけに、名乗って返す）
    ///   - remark: 人間が自由に書いた言葉。名前があれば、その人が答える
    func replier(among ais: [Int], seers: Set<Int>, remark: String?, using random: inout SeededGenerator) -> Int? {
        guard let last = lastSpeech else { return nil }
        let others = ais.filter { $0 != last.player && alive.contains($0) }
        if let target = last.move.target, last.move.pressures(target) { return others.first { $0 == target } }
        if let remark, let named = others.first(where: { remark.contains(name($0)) }) { return named }
        switch last.move {
        case .callForSeer, .divination:
            if let seer = others.first(where: seers.contains) { return seer }
        case .testify(let clue):
            if let witness = contradicts(clue, by: last.player), others.contains(witness) { return witness }
        default: break
        }
        // 話しかけた相手が答えるのがふつう。毎回だと単調なので、ときどきほかの人が口をはさむ
        if let target = last.move.target, others.contains(target), remark != nil || Bool.random(using: &random) { return target }
        return others.randomElement(using: &random)
    }
}

extension Strategy {
    /// 直前の発言への返事
    /// - Parameter isRemark: 人間が自由に書いた言葉が付いている
    func reply(isRemark: Bool) -> Move? {
        guard let move = firstThought(isRemark: isRemark) else { return nil }
        guard case .react(let id, let agrees, _) = move else { return move }
        // 同じ相手に同じ理由を二度言わない
        let said = state.today.filter { $0.player == viewer && $0.move.target == id }.compactMap(\.move.reason)
        if !said.contains(move.reason ?? "") { return move }
        let again = agrees ? "話を聞いて、考えは変わらない" : "説明を聞いても、まだ疑いが晴れない"
        return said.contains(again) ? .answer(to: id, view: view) : .react(to: id, agrees: agrees, reason: again)
    }

    private func firstThought(isRemark: Bool) -> Move? {
        guard let last = state.lastSpeech, last.player != viewer else { return nil }
        if last.move.pressures(viewer) { return .defend(against: last.player, charge: last.move.charge, view: isRemark ? view : nil) }
        if isRemark { return .answer(to: last.player, view: view) }
        func react(_ agrees: Bool, _ reason: String) -> Move { .react(to: last.player, agrees: agrees, reason: reason) }
        switch last.move {
        case .testify(let clue):
            if state.contradicts(clue, by: last.player) == viewer {
                return react(false, "\(state.name(clue.target))について自分が見たことと、話が合わない")
            }
            return clue.target == viewer ? react(true, "見ていてくれて助かった") : view(on: clue.target, defendedBy: last.player)
        case .trust(let id, _):
            return id == viewer ? react(true, "信じてもらえてうれしい") : view(on: id, defendedBy: last.player)
        case .divination(let result, _):
            let trust = trust(in: last.player)
            if trust < 0.3 { return react(false, "\(state.name(last.player))は偽の占い師だと思う") }
            if state.claims.count > 1 { return react(true, "占い師が2人いるので決めつけず、どちらの話に筋が通るか見極めたい") }
            return react(true, result.target == viewer ? "自分は人狼ではないので、その占いは合っている" : "ほかに占い師だと名乗る人がいないので、今は信じる")
        case .callForSeer:
            return react(true, "占い師の話が聞ければ、考える材料が増える")
        case .defend, .answer, .suspect, .react:
            return judgement(of: last.player)
        }
    }

    /// `player` の言い分に納得するか
    private func judgement(of player: Int) -> Move {
        let opinion = opinion(of: player)
        guard opinion.score > Self.doubtLine else {
            return .react(to: player, agrees: true, reason: opinion.score < -0.5 ? opinion.reason : "説明に筋が通っていて、今のところ疑うほどではない")
        }
        return .react(to: player, agrees: false, reason: opinion.reason)
    }

    /// `speaker` がかばった人を、自分はどう思うか
    private func view(on player: Int, defendedBy speaker: Int) -> Move {
        let opinion = opinion(of: player)
        return opinion.score > Self.doubtLine
            ? .react(to: speaker, agrees: false, reason: "\(state.name(player))はまだ疑わしい。\(opinion.reason)")
            : .react(to: speaker, agrees: true, reason: "自分も、今のところ\(state.name(player))を疑う理由はない")
    }

    /// 誰が怪しいか聞かれたときの答え。ほかの質問に渡すとそちらに引っぱられるので、聞かれていなければ空
    private var view: String {
        guard let said = state.lastSpeech?.text, said.contains("誰") || said.contains("だれ") else { return "" }
        return mostSuspicious().map { "いちばん怪しいと思うのは\(state.name($0.player))。理由は、\($0.reason)" } ?? "まだ誰が怪しいか決められない"
    }

    /// これより点が高い人の言い分には納得しない
    private static let doubtLine = 0.8
}
