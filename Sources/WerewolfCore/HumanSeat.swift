import Foundation

/// 人間が動かす席。決めることがあるときだけ、画面に尋ねる
public struct HumanSeat {
    let id: Int
    /// 話す番。選べる行動から 1 つと、そのセリフ。黙るなら nil
    let act: (GameState, [Move]) async throws -> (move: Move, text: String)?
    let vote: (GameState) async throws -> Int
    /// 占い師なら占う相手、人狼なら襲う相手
    let night: (GameState, _ candidates: [Int]) async throws -> Int

    public init(
        id: Int,
        act: @escaping (GameState, [Move]) async throws -> (move: Move, text: String)?,
        vote: @escaping (GameState) async throws -> Int,
        night: @escaping (GameState, [Int]) async throws -> Int
    ) {
        self.id = id
        self.act = act
        self.vote = vote
        self.night = night
    }

    /// 人間が選べる行動
    /// - Parameter known: 本物の占い師が知っている結果。占い師でないなら nil で、好きな結果を騙れる
    /// - Parameter clues: 話せる目撃。人狼と狂人には、嘘の目撃をいくつも渡す
    static func options(state: GameState, player: Int, known: [Divination]?, clues: [Clue] = []) -> [Move] {
        let others = state.alive.filter { $0 != player }
        let told = state.claims.first { $0.player == player }?.results
        let toldTargets = (told ?? []).map(\.target)
        // 占い師は 1 日に 1 人しか占えないので、騙るときも日数より多くは言えない
        let results = known ?? (toldTargets.count >= state.day ? [] : others.flatMap {
            [Divination(target: $0, isWolf: true), Divination(target: $0, isWolf: false)]
        })
        let accuser = state.today.last { $0.move.pressures(player) }
        let hasTestified = state.today.contains { if case .testify = $0.move { $0.player == player } else { false } }
        return (hasTestified ? [] : clues.map { .testify($0) })
            + others.map { .suspect($0, reason: nil) }
            + others.map { .trust($0, reason: "") }
            + (accuser.map { [.defend(against: $0.player, charge: $0.move.charge)] } ?? [])
            + results.filter { !toldTargets.contains($0.target) }.map { .divination($0, isFirstClaim: told == nil) }
            + (state.claims.isEmpty ? [.callForSeer] : [])
    }

    /// 人間の書いた文を記録に入れられる形にする（司会や別の人の発言に見せかけられないようにする）
    public static func cleaned(_ text: String, limit: Int) -> String {
        String(text.split(whereSeparator: \.isNewline).joined(separator: " ")
            .filter { !"【】：:".contains($0) }
            .trimmingCharacters(in: .whitespaces).prefix(limit))
    }
}
