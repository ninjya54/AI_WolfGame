/// 試合を最後まで進める。セリフの文章だけを `speak` に任せるので、同じ種なら誰が書いても同じ展開になる
public struct GameRunner: Sendable {
    public typealias Speak = (_ state: GameState, _ speaker: Player, _ move: Move) async throws -> String

    public static let fivePlayerRoles: [Role] = [.villager, .villager, .seer, .werewolf, .possessed]
    static let roundsPerDay = 3
    static let fakeClaimRate = 0.8

    let players: [Player]
    let seed: UInt64

    public init(players: [Player] = Player.sampleCast, seed: UInt64) {
        precondition(players.count == Self.fivePlayerRoles.count, "5 人戦だけに対応")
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

        var state = GameState(players: players, roles: roles)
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
            if fakesSeer, possessed != human?.id, state.alive.contains(possessed),
               let target = state.alive.filter({ id in
                   id != possessed && !(results[possessed] ?? []).contains { $0.target == id }
               }).randomElement(using: &random) {
                results[possessed, default: []].append(Divination(target: target, isWolf: Bool.random(using: &random)))
            }

            for round in 0..<Self.roundsPerDay {
                for id in state.alive.shuffled(using: &random) {
                    if let human, human.id == id {
                        let options = HumanSeat.options(state: state, player: id, known: roles[id] == .seer ? results[id] ?? [] : nil)
                        if let (move, text) = try await human.act(state, options) {
                            await advance(.speech(player: id, move: move, text: text))
                        }
                        continue
                    }
                    let told = state.claims.first { $0.player == id }?.results.count ?? 0
                    let untold = (results[id] ?? []).dropFirst(told).first
                    guard let move = strategy(state, id).move(
                        round: round, lastRound: Self.roundsPerDay - 1, divination: untold),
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
}
