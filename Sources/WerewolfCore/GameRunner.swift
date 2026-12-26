/// 試合を最後まで進める。セリフの文章だけを `speak` に任せるので、同じ種なら誰が書いても同じ展開になる
public struct GameRunner: Sendable {
    public typealias Speak = (_ state: GameState, _ speaker: Player, _ move: Move) async throws -> String

    public static let fivePlayerRoles: [Role] = [.villager, .villager, .seer, .werewolf, .possessed]
    /// ひとつの発言から続く返事の数（本人の返事と、それを聞いた人の一言）
    static let repliesPerTopic = 2
    /// 人間は、これだけ AI の発言が続いたら話せる
    static let humanTurnInterval = 4
    /// 疑われた人間が、ひとつの話題の中で言い返せる回数
    static let humanRepliesPerTopic = 2
    static let fakeClaimRate = 0.8

    /// 昨夜、怪しいところを見られる割合。人狼のほうが見られやすい
    static let wolfSightingRate = 0.5
    static let humanSightingRate = 0.35
    /// 人狼と狂人が、嘘で誰かを怪しく言う割合
    static let slanderRate = 0.75
    /// 現場の手がかりが、本当に人狼に当てはまる割合
    static let trueTraceRate = 0.65

    let scenario: Scenario
    let players: [Player]
    let seed: UInt64

    public init(scenario: Scenario = .inn, players: [Player] = Player.sampleCast, seed: UInt64) {
        precondition(players.count == Self.fivePlayerRoles.count, "5 人戦だけに対応")
        self.scenario = scenario
        self.players = players
        self.seed = seed
    }

    /// - Parameters:
    ///   - human: 人間の席。nil なら全員を AI が動かす
    ///   - onEvent: 状態が変わるたびに呼ぶ（配役の直後にも 1 回）
    public func run(
        human: HumanSeat? = nil, onEvent: (GameState) async -> Void = { _ in }, speak: Speak
    ) async throws -> GameState {
        var random = SeededGenerator(seed: seed)
        let roles = Dictionary(uniqueKeysWithValues: zip(players.map(\.id), Self.fivePlayerRoles.shuffled(using: &random)))
        let impressions = Dictionary(uniqueKeysWithValues: players.map { viewer in
            (viewer.id, Dictionary(uniqueKeysWithValues: players.map { ($0.id, Double.random(in: 0...0.3, using: &random)) }))
        })
        func strategy(_ state: GameState, _ viewer: Int) -> Strategy {
            Strategy(state: state, viewer: viewer, impressions: impressions[viewer] ?? [:])
        }
        func holder(of role: Role) -> Int { roles.first { $0.value == role }!.key }
        let (seer, wolf, possessed) = (holder(of: .seer), holder(of: .werewolf), holder(of: .possessed))
        let fakesSeer = Double.random(in: 0..<1, using: &random) < Self.fakeClaimRate

        var state = GameState(scenario: scenario, players: players, roles: roles)
        await onEvent(state)
        func advance(_ event: Event) async {
            state = state.applying(event)
            await onEvent(state)
        }
        /// 本人だけが知っている占いの結果（狂人の分は嘘の結果）
        var results: [Int: [Divination]] = [:]
        var victim: Int?

        while true {
            // 夜の占い（1 日目の前の夜を含む）
            let known = results[seer] ?? []
            let unknown = state.alive.filter { id in id != seer && !known.contains { $0.target == id } }
            if state.alive.contains(seer), !unknown.isEmpty {
                let target = if let human, human.id == seer {
                    try await human.night(state, unknown)
                } else {
                    strategy(state, seer).divinationTarget(known: known)
                }
                if let target { results[seer] = known + [Divination(target: target, isWolf: target == wolf)] }
            }
            await advance(.morning(day: state.day + 1, victim: victim))
            if let winner = state.winner {
                await advance(.ended(winner))
                return state
            }
            if state.day == 1, let trace = trace(wolf: wolf, using: &random) { await advance(.evidence(trace)) }
            let clues = self.clues(state, human: human?.id, using: &random)
            if fakesSeer, possessed != human?.id, state.alive.contains(possessed),
               let target = state.alive.filter({ id in
                   id != possessed && !(results[possessed] ?? []).contains { $0.target == id }
               }).randomElement(using: &random) {
                results[possessed, default: []].append(Divination(target: target, isWolf: Bool.random(using: &random)))
            }

            let ais = state.alive.filter { $0 != human?.id }
            var speechesSinceHuman = 0
            var remark: String?
            func untold(_ id: Int) -> Divination? {
                (results[id] ?? []).dropFirst(state.claims.first { $0.player == id }?.results.count ?? 0).first
            }
            func say(_ id: Int, _ move: Move) async throws {
                let text = try await speak(state, state.player(id), move)
                remark = nil
                speechesSinceHuman += 1
                await advance(.speech(player: id, move: move, text: text))
            }
            /// 人間に話す番を渡す。黙っていたら false
            func askHuman() async throws -> Bool {
                guard let human, state.alive.contains(human.id) else { return false }
                speechesSinceHuman = 0
                let known = roles[human.id] == .seer ? results[human.id] ?? [] : nil
                let options = HumanSeat.options(state: state, player: human.id, known: known, clues: clues[human.id] ?? [])
                guard let (move, text) = try await human.act(state, options) else { return false }
                // 決まった文のほかに書き足した言葉があれば、それに答えてもらう
                remark = text == SpeechPrompt.fallback(state, speaker: state.player(human.id), move: move) ? nil : text
                await advance(.speech(player: human.id, move: move, text: text))
                return true
            }
            /// 直前の発言への返事を続ける。疑われた人間には、その場で番を渡す
            func converse() async throws {
                var replies = 0
                var humanReplies = 0
                while let last = state.lastSpeech {
                    if let human, last.player != human.id, last.move.pressures(human.id), humanReplies < Self.humanRepliesPerTopic {
                        guard try await askHuman() else { return }
                        humanReplies += 1
                        replies = Self.repliesPerTopic - 1
                        continue
                    }
                    // 賛成で話は一区切り
                    if case .react(_, agrees: true, _) = last.move, last.player != human?.id { return }
                    let seers = Set(ais.filter { untold($0) != nil })
                    guard replies < Self.repliesPerTopic,
                          let id = state.replier(among: ais, seers: seers, remark: remark, using: &random) else { return }
                    replies += 1
                    if let result = untold(id), last.move.invitesSeer {
                        try await say(id, .divination(result, isFirstClaim: !state.claims.contains { $0.player == id }))
                    } else if let move = strategy(state, id).reply(isRemark: remark != nil) {
                        try await say(id, move)
                    } else { return }
                }
            }
            func humanTurn() async throws {
                if try await askHuman() { try await converse() }
            }

            // 昨夜のことを 1 人ずつ切り出し、そのつど返事をし合う
            var waiting = ais.shuffled(using: &random)
            while !waiting.isEmpty {
                // いま話に出ている人について話せる人がいれば、続けて話す
                let topic = state.lastSpeech.map { [$0.player, $0.move.target ?? $0.player] } ?? []
                let index = waiting.firstIndex { id in
                    id != state.lastSpeech?.player && clues[id]?.first.map { topic.contains($0.target) } == true
                } ?? waiting.firstIndex { $0 != state.lastSpeech?.player } ?? 0
                let id = waiting.remove(at: index)
                if let result = untold(id) {
                    try await say(id, .divination(result, isFirstClaim: !state.claims.contains { $0.player == id }))
                } else if let clue = clues[id]?.first, !state.claims.contains(where: { $0.player == id && $0.results.count == state.day }) {
                    try await say(id, .testify(clue))
                } else { continue }
                try await converse()
                if speechesSinceHuman >= Self.humanTurnInterval { try await humanTurn() }
            }
            // 出そろった話をもとに、誰が怪しいかを話し合う
            var accusers = ais.shuffled(using: &random)
            for _ in 0..<(ais.count > 3 ? 2 : 1) {
                guard let index = accusers.firstIndex(where: { $0 != state.lastSpeech?.player }) else { break }
                let id = accusers.remove(at: index)
                guard let move = strategy(state, id).accusation() else { continue }
                try await say(id, move)
                try await converse()
            }
            try await humanTurn()

            var votes: [Int: Int] = [:]
            var reasons: [Int: String] = [:]
            for id in state.alive {
                if let human, human.id == id {
                    votes[id] = try await human.vote(state)
                } else if let choice = strategy(state, id).mostSuspicious() {
                    votes[id] = choice.player
                    reasons[id] = choice.reason
                }
            }
            await advance(.votes(votes, reasons: reasons))
            if let target = GameState.topVoted(votes, using: &random) { await advance(.executed(target)) }
            if let winner = state.winner {
                await advance(.ended(winner))
                return state
            }
            victim = if let human, human.id == wolf {
                try await human.night(state, state.alive.filter { $0 != wolf })
            } else {
                strategy(state, wolf).attackTarget(using: &random)
            }
        }
    }

    /// 各自が昨夜見たこと。村人と占い師は見たとおり、人狼と狂人は作り話
    private func clues(_ state: GameState, human: Int?, using random: inout SeededGenerator) -> [Int: [Clue]] {
        var told = Set(state.testimonies.map(\.clue.what))
        var clues: [Int: [Clue]] = [:]
        func make(_ target: Int, _ isSuspicious: Bool) -> Clue {
            let clue = scenario.clue(about: target, isSuspicious: isSuspicious, told: told, using: &random)
            told.insert(clue.what)
            return clue
        }
        for id in state.alive {
            let others = state.alive.filter { $0 != id }
            let isLiar = state.roles[id] == .werewolf || state.roles[id] == .possessed
            if isLiar, id == human {
                clues[id] = others.flatMap { [make($0, true), make($0, false)] }
            } else if let target = others.randomElement(using: &random) {
                let rate = isLiar ? Self.slanderRate : state.roles[target] == .werewolf ? Self.wolfSightingRate : Self.humanSightingRate
                clues[id] = [make(target, Double.random(in: 0..<1, using: &random) < rate)]
            }
        }
        return clues
    }

    /// 当てはまる人が 1 人だけ、または全員になる手がかりは使わない
    private func trace(wolf: Int, using random: inout SeededGenerator) -> Scenario.Trace? {
        let present = Set(players.map(\.id))
        let usable = scenario.traces.filter { (2..<present.count).contains(present.intersection($0.fits).count) }
        let isTrue = Double.random(in: 0..<1, using: &random) < Self.trueTraceRate
        return usable.filter { $0.fits.contains(wolf) == isTrue }.randomElement(using: &random)
    }
}
