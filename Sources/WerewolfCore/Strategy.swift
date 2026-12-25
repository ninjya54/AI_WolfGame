/// 各プレイヤーの判断。公開情報と本人が知っていることだけを使う
struct Strategy {
    let state: GameState
    let viewer: Int
    /// 手がかりがないときの、相手ごとの印象（0〜0.3）
    let impressions: [Int: Double]

    struct Opinion {
        let score: Double
        /// 疑う理由・信じる理由（いちばん強い事実）
        let reason: String
    }

    private static let hunches = ["話し方が落ち着きすぎている気がする", "なんとなく様子がおかしい気がする", "本音を隠している気がする"]
    private func hunch(about player: Int) -> String { Self.hunches[(viewer + player + state.day) % Self.hunches.count] }

    /// 名乗り出た占い師をどれだけ本物と思うか（0〜1）
    func trust(in claimant: Int) -> Double {
        if claimant == viewer { return 1 }
        let claims = state.claims
        let results = claims.first { $0.player == claimant }?.results ?? []
        // 自分も名乗っている、または自分を人狼だと言う相手は偽物だと言うしかない（人狼・狂人が村人のふりをするときも同じ）
        if claims.contains(where: { $0.player == viewer }) || state.roles[viewer] == .seer { return 0 }
        if results.contains(where: { $0.isWolf && $0.target == viewer }) { return 0 }
        // 人狼は 1 人なので、人狼だと言った相手が死んでも試合が続いていれば偽物
        if results.contains(where: { $0.isWolf && !state.alive.contains($0.target) }) { return 0 }
        if state.victims.contains(claimant) { return 0.9 }
        if claims.contains(where: { state.victims.contains($0.player) }) { return 0.1 }
        return claims.count == 1 ? 0.8 : 0.5
    }

    func opinion(of player: Int) -> Opinion {
        var facts: [(weight: Double, reason: String)] = [(impressions[player] ?? 0, hunch(about: player))]
        for claim in state.claims {
            let trust = trust(in: claim.player)
            if claim.player == player, trust < 0.3 {
                facts.append((1.5, "\(state.name(player))は偽の占い師だと思う"))
            }
            for result in claim.results where result.target == player && trust > 0 {
                let source = claim.player == viewer ? "自分" : state.name(claim.player)
                // 自分の占いは、ほかのどんな話より確か
                let certainty = claim.player == viewer ? 10.0 : trust
                facts.append(
                    result.isWolf
                        ? (3 * certainty, "\(source)の占いで人狼と出ている")
                        : (-2 * certainty, "\(source)の占いで人狼ではないと出ている"))
            }
        }
        facts += behaviour(of: player) + material(on: player)
        if state.today.contains(where: { $0.player == player && $0.move.accuses(viewer) }) {
            facts.append((0.4, Move.grudge))
        }
        for case .votes(let votes) in state.events {
            // 試合が続いているなら、処刑された人は人狼ではなかった（自分も同じ人に投票したなら責められない）
            if let target = votes[player], state.executed.contains(target), votes[viewer] != target {
                facts.append((0.6, "昨日、人狼ではなかった\(state.name(target))に投票していた"))
            }
        }
        let score = facts.reduce(0) { $0 + $1.weight }
        let strongest = facts.max { score >= 0 ? $0.weight < $1.weight : $0.weight > $1.weight }
        return Opinion(score: score, reason: strongest?.reason ?? hunch(about: player))
    }

    /// 目撃・手がかり・もとの関係から言えること
    private func material(on player: Int) -> [(weight: Double, reason: String)] {
        var facts: [(weight: Double, reason: String)] = []
        let testimonies = state.testimonies
        for (_, witness, clue) in testimonies where clue.target == player {
            let belief = belief(in: witness)
            let source = witness == viewer ? "自分は見た。昨夜、\(state.name(player))が" : "\(state.name(witness))の話では、昨夜、"
            facts.append((clue.isSuspicious ? 0.9 * belief : -0.7 * belief, source + clue.what))
        }
        // 同じ夜の同じ人について、話が食い違っている
        for mine in testimonies where mine.witness == player {
            let conflicts = testimonies.filter {
                $0.witness != player && $0.day == mine.day && $0.clue.target == mine.clue.target
                    && $0.clue.isSuspicious != mine.clue.isSuspicious
            }
            let subject = state.name(mine.clue.target)
            if conflicts.contains(where: { $0.witness == viewer }) {
                facts.append((0.7, "\(subject)についての話が、自分の見たことと食い違う"))
            } else if let other = conflicts.first {
                facts.append((0.25, "\(subject)についての話が、\(state.name(other.witness))の話と食い違う"))
            }
        }
        for trace in state.evidence {
            facts.append(trace.fits.contains(player) ? (0.35, "手がかりのとおり、\(trace.reason)") : (-0.2, "現場の手がかりに当てはまらない"))
        }
        for tie in state.scenario.ties where tie.links(viewer, player) {
            facts.append((tie.isFriendly ? -0.3 : 0.25, "もともと「\(tie.text)」という間柄だ"))
        }
        return facts
    }

    /// 目撃の話をどれだけ信じるか（0〜1）
    private func belief(in witness: Int) -> Double {
        if witness == viewer { return 1 }
        let isBranded = state.claims.contains { claim in
            trust(in: claim.player) >= 0.5 && claim.results.contains { $0.target == witness && $0.isWolf }
        }
        let isFakeSeer = state.claims.contains { $0.player == witness } && trust(in: witness) < 0.3
        return isBranded || isFakeSeer ? 0.15 : 0.6
    }

    /// 今日の話し合いでの振る舞いから言えること（どれも記録にある事実）
    private func behaviour(of player: Int) -> [(weight: Double, reason: String)] {
        var facts: [(weight: Double, reason: String)] = []
        let claimants = state.claims.map(\.player)
        if claimants.contains(player) {
            // 本物かもしれない人を、決め手なしに処刑しない
            if trust(in: player) >= 0.3 { facts.append((-0.6, "占い師を名乗っていて、本物かもしれない")) }
        } else if claimants.count >= 2 {
            facts.append((0.3, "占い師を名乗っていない人の中に人狼がいそうだ"))
        }
        let theirs = state.today.enumerated().filter { $0.element.player == player }
        for (index, speech) in theirs {
            guard case .suspect(let target, _) = speech.move,
                  let leader = state.today[..<index].first(where: { $0.player != player && $0.move.accuses(target) })
            else { continue }
            if leader.player != viewer {
                facts.append((0.35, "\(state.name(leader.player))の意見に乗って\(state.name(target))を疑っただけに見える"))
            }
            break
        }
        let defended = theirs.contains { if case .defend = $0.element.move { true } else { false } }
        if defended, !theirs.contains(where: { if case .suspect = $0.element.move { true } else { false } }) {
            facts.append((0.4, "言い返すばかりで、誰が怪しいか言っていない"))
        }
        return facts
    }

    /// 今日すでに出た意見なら、同じ理由を繰り返さずに賛成だと言う。自分がもう理由を言った相手なら nil
    private func freshReason(_ reason: String, for target: Int) -> String? {
        let accusations = state.today.filter { $0.move.accuses(target) }
        if accusations.contains(where: { $0.player == viewer }) { return nil }
        if let first = accusations.first(where: { $0.move.reason == reason }) {
            return "\(state.name(first.player))の意見に賛成だ"
        }
        return reason
    }

    private var others: [Int] { state.alive.filter { $0 != viewer } }

    /// いちばん怪しいと思う相手（投票先でもある）
    func mostSuspicious() -> (player: Int, reason: String)? {
        others.map { ($0, opinion(of: $0)) }.max { $0.1.score < $1.1.score }.map { ($0.0, $0.1.reason) }
    }

    private func mostTrusted() -> (player: Int, reason: String)? {
        others.map { ($0, opinion(of: $0)) }.min { $0.1.score < $1.1.score }
            .flatMap { $0.1.score < -0.5 ? ($0.0, $0.1.reason) : nil }
    }

    /// 今回の発言で伝えること
    /// - Parameters:
    ///   - divination: 占い師（とそのふりをする人）が、まだ言っていない結果
    ///   - clue: 昨夜見たこと
    func move(round: Int, lastRound: Int, divination: Divination?, clue: Clue?) -> Move? {
        if let divination {
            return .divination(divination, isFirstClaim: !state.claims.contains { $0.player == viewer })
        }
        let mine = state.today.filter { $0.player == viewer }.map(\.move)
        let hasTestified = mine.contains { if case .testify = $0 { true } else { false } }
        if round == 0, let clue { return .testify(clue) }
        let hasDefended = mine.contains { if case .defend = $0 { true } else { false } }
        if !hasDefended, let accuser = state.today.last(where: { $0.move.pressures(viewer) }) {
            return .defend(against: accuser.player, charge: accuser.move.charge)
        }
        if round < lastRound, !hasTestified, let clue { return .testify(clue) }
        guard let suspect = mostSuspicious() else { return nil }
        let reason = freshReason(suspect.reason, for: suspect.player)
        if round == lastRound { return .declareVote(suspect.player, reason: reason) }
        if state.claims.isEmpty, !state.today.contains(where: { $0.move == .callForSeer }) { return .callForSeer }
        // 同じことを二度言わない
        let alreadySuspected = mine.contains { if case .suspect = $0 { true } else { false } }
        if round == 0 || alreadySuspected, let trusted = mostTrusted() {
            return .trust(trusted.player, reason: trusted.reason)
        }
        return .suspect(suspect.player, reason: reason)
    }

    // MARK: 夜の行動

    func divinationTarget(known: [Divination]) -> Int? {
        others.filter { id in !known.contains { $0.target == id } }
            .max { opinion(of: $0).score < opinion(of: $1).score }
    }

    /// 占い師を名乗った人を優先して襲う。ただし、自分を人間だと言った偽物（味方の狂人）は残す
    func attackTarget(using random: inout SeededGenerator) -> Int? {
        let claimants = state.claims.filter { claim in
            others.contains(claim.player) && !claim.results.contains { $0.target == viewer && !$0.isWolf }
        }.map(\.player)
        return (claimants.isEmpty ? others : claimants).randomElement(using: &random)
    }
}
