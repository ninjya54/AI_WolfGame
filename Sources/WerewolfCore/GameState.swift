import Foundation

/// 試合の状態。値型で、進めるたびに新しい値を返す
public struct GameState: Sendable {
    public let scenario: Scenario
    public let players: [Player]
    /// 全員の役職（公開しない。プロンプトにも入れない）
    public let roles: [Int: Role]
    public let alive: [Int]
    public let day: Int
    public let events: [Event]

    public init(scenario: Scenario = .inn, players: [Player], roles: [Int: Role]) {
        self.init(scenario: scenario, players: players, roles: roles, alive: players.map(\.id), day: 0, events: [])
    }

    private init(scenario: Scenario, players: [Player], roles: [Int: Role], alive: [Int], day: Int, events: [Event]) {
        self.scenario = scenario
        self.players = players
        self.roles = roles
        self.alive = alive
        self.day = day
        self.events = events
    }

    public func player(_ id: Int) -> Player { players.first { $0.id == id } ?? Player(id: id, name: "?", persona: "") }
    public func name(_ id: Int) -> String { player(id).name }

    /// 関係の説明。人の名前を入れて返す
    /// - Parameter speaker: この人が話すときは、本人の名前を「自分」にする
    public func text(of tie: Scenario.Tie, saidBy speaker: Int? = nil) -> String {
        players.reduce(tie.text) { $0.replacingOccurrences(of: "{\($1.id)}", with: $1.id == speaker ? "自分" : $1.name) }
    }

    public func applying(_ event: Event) -> GameState {
        var alive = alive
        var day = day
        switch event {
        case .morning(let newDay, let victim):
            day = newDay
            alive.removeAll { $0 == victim }
        case .executed(let id):
            alive.removeAll { $0 == id }
        case .evidence, .speech, .votes, .ended:
            break
        }
        return GameState(scenario: scenario, players: players, roles: roles, alive: alive, day: day, events: events + [event])
    }

    public var winner: Team? {
        let wolves = alive.count { roles[$0] == .werewolf }
        if wolves == 0 { return .village }
        return wolves * 2 >= alive.count ? .werewolf : nil
    }

    // MARK: 公開情報

    /// 占い師を名乗った人と、その人が言った結果（名乗った順）
    public var claims: [(player: Int, results: [Divination])] {
        var claims: [(player: Int, results: [Divination])] = []
        for case .speech(let player, .divination(let result, _), _) in events {
            if let index = claims.firstIndex(where: { $0.player == player }) {
                claims[index].results.append(result)
            } else {
                claims.append((player, [result]))
            }
        }
        return claims
    }

    /// 話に出た目撃（日ごと）
    public var testimonies: [(day: Int, witness: Int, clue: Clue)] {
        var day = 0
        return events.compactMap { event in
            if case .morning(let newDay, _) = event { day = newDay }
            guard case .speech(let witness, .testify(let clue), _) = event else { return nil }
            return (day, witness, clue)
        }
    }

    var evidence: [Scenario.Trace] { events.compactMap { if case .evidence(let trace) = $0 { trace } else { nil } } }
    var victims: [Int] { events.compactMap { if case .morning(_, let victim) = $0 { victim } else { nil } } }
    var executed: [Int] { events.compactMap { if case .executed(let id) = $0 { id } else { nil } } }

    /// 今日の発言
    var today: [(player: Int, move: Move)] {
        let start = events.lastIndex { if case .morning = $0 { true } else { false } } ?? 0
        return events[start...].compactMap {
            if case .speech(let player, let move, _) = $0 { (player, move) } else { nil }
        }
    }

    /// 最多得票。同数なら、その中からくじで決める
    static func topVoted(_ votes: [Int: Int], using random: inout SeededGenerator) -> Int? {
        let counts = Dictionary(grouping: votes.values, by: { $0 }).mapValues(\.count)
        guard let top = counts.values.max() else { return nil }
        return counts.filter { $0.value == top }.keys.sorted().randomElement(using: &random)
    }
}
