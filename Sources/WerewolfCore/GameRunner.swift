/// 試合を最後まで進める。セリフの文章だけを `speak` に任せるので、同じ種なら誰が書いても同じ展開になる
public struct GameRunner: Sendable {
    public typealias Speak = (_ state: GameState, _ speaker: Player, _ move: Move) async throws -> String

    public static let fivePlayerRoles: [Role] = [.villager, .villager, .seer, .werewolf, .possessed]
    static let roundsPerDay = 3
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

            for round in 0..<Self.roundsPerDay {
                var order = state.alive.shuffled(using: &random)
                // 同じ人が続けて話さないようにする
                if order.first == state.today.last?.player { order.append(order.removeFirst()) }
                for id in order {
                    if let human, human.id == id {
                        let options = HumanSeat.options(state: state, player: id, known: roles[id] == .seer ? results[id] ?? [] : nil,
                            clues: clues[id] ?? [])
                        if let (move, text) = try await human.act(state, options) {
                            await advance(.speech(player: id, move: move, text: text))
                        }
                        continue
                    }
                    let told = state.claims.first { $0.player == id }?.results.count ?? 0
                    let untold = (results[id] ?? []).dropFirst(told).first
                    guard let move = strategy(state, id).move(
                        round: round, lastRound: Self.roundsPerDay - 1, divination: untold, clue: clues[id]?.first),
                        let speaker = players.first(where: { $0.id == id })
                    else { continue }
                    let text = try await speak(state, speaker, move)
                    await advance(.speech(player: id, move: move, text: text))
                }
            }

            var votes: [Int: Int] = [:]
            for id in state.alive {
                votes[id] = if let human, human.id == id {
                    try await human.vote(state)
                } else {
                    strategy(state, id).mostSuspicious()?.player
                }
            }
            await advance(.votes(votes))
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
