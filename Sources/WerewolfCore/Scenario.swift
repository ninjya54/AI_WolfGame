/// 試合の舞台。事件・立場・関係と、話し合いの材料（目撃・手がかり）をまとめて持つ
public struct Scenario: Sendable, Identifiable {
    /// 登場人物の立場。並びは Player の id（最後が人間）
    public struct Part: Sendable {
        /// 画面の名前の下にも出すので短く
        public let title: String
        public let intro: String
        /// AI が演じるための性格と内心。画面には出さない
        let acting: String
        /// この立場に合う年代
        var ages = CastMember.Age.allCases
    }

    /// 二人の関係。書いていない組は初対面
    public struct Tie: Sendable {
        public let first: Int
        public let second: Int
        /// {0} のように書いた所には、その id の人の名前が入る（画面には GameState.text(of:) を通して出す）
        public let text: String
        let isFriendly: Bool

        func links(_ a: Int, _ b: Int) -> Bool { (first, second) == (a, b) || (first, second) == (b, a) }
    }

    /// 怪しい目撃と、見られた人の言い分
    struct Sighting: Sendable {
        let what: String
        let excuse: String
    }

    /// 現場の手がかり。`fits` は当てはまる人
    public struct Trace: Sendable, Equatable {
        let text: String
        let reason: String
        let fits: [Int]
    }

    public let id: String
    public let title: String
    public let opening: String
    /// 多数決で選ばれた人を閉じ込める場所
    let jail: String
    let parts: [Part]
    let ties: [Tie]
    let sightings: [Sighting]
    /// 怪しくない目撃
    let alibis: [String]
    let traces: [Trace]

    public func part(of id: Int) -> Part { parts.indices.contains(id) ? parts[id] : parts[parts.count - 1] }

    /// その場にいる人どうしの関係だけ
    public func ties(among players: [Int]) -> [Tie] {
        ties.filter { players.contains($0.first) && players.contains($0.second) }
    }

    /// まだ誰も話していない目撃を 1 つ作る
    func clue(about target: Int, isSuspicious: Bool, told: Set<String>, using random: inout SeededGenerator) -> Clue {
        if isSuspicious {
            let fresh = sightings.filter { !told.contains($0.what) }
            let pick = (fresh.isEmpty ? sightings : fresh).randomElement(using: &random)!
            return Clue(target: target, isSuspicious: true, what: pick.what, excuse: pick.excuse)
        }
        let fresh = alibis.filter { !told.contains($0) }
        return Clue(target: target, isSuspicious: false, what: (fresh.isEmpty ? alibis : fresh).randomElement(using: &random)!, excuse: "")
    }
}

/// 昨夜見たこと。人狼と狂人は嘘を言うことがある
public struct Clue: Sendable, Hashable {
    public let target: Int
    public let isSuspicious: Bool
    let what: String
    let excuse: String
}
