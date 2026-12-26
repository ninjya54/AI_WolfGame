public enum Team: Sendable { case village, werewolf }

public enum Role: String, Sendable, CaseIterable {
    case villager = "村人"
    case seer = "占い師"
    case werewolf = "人狼"
    case possessed = "狂人"
}

public struct Player: Sendable, Equatable, Identifiable {
    public let id: Int
    public let name: String
    /// 性格と口調（セリフの書き方だけに使い、判断には使わない）
    public let persona: String
    let voice: SeerVoice
    /// 疑われると焦らずに怒る
    let isHotheaded: Bool
    /// 絵の番号。人間は nil
    public let look: Int?
    /// 「若い女性」など。人間は空
    public let profile: String

    public init(
        id: Int, name: String, persona: String, voice: SeerVoice = .neutral, isHotheaded: Bool = false,
        look: Int? = nil, profile: String = ""
    ) {
        self.id = id
        self.name = name
        self.persona = persona
        self.voice = voice
        self.isHotheaded = isHotheaded
        self.look = look
        self.profile = profile
    }
}

/// 占い師の名乗りと結果の言い方。AI は言い間違えるので、この文をそのまま使う（◯ に相手の名前が入る）
public struct SeerVoice: Sendable, Equatable {
    let claim: String
    let wolf: String
    let human: String

    public static let neutral = SeerVoice(claim: "占い師です。", wolf: "占いの結果、◯は人狼でした。", human: "占いの結果、◯は人狼ではありませんでした。")
}

/// セリフに付けるマーク。公開された行動だけから決めるので、役職は表れない
public enum Mood: Sendable { case anger, sweat, doubt, trust, seer, reply }

public struct Divination: Sendable, Hashable {
    public let target: Int
    public let isWolf: Bool

    public init(target: Int, isWolf: Bool) {
        self.target = target
        self.isWolf = isWolf
    }
}

/// 発言で伝える中身。コードが決め、AI は言い回しだけを書く
public enum Move: Sendable, Hashable {
    case callForSeer
    /// 昨夜見たことを話す
    case testify(Clue)
    /// 占い師だと名乗って結果を言う（2 日目以降は新しい結果の報告）
    case divination(Divination, isFirstClaim: Bool)
    /// `reason` が nil なら、今日すでに理由を言った相手
    case suspect(Int, reason: String?)
    case trust(Int, reason: String)
    /// 疑われて言い返す。`charge` は相手が挙げた理由、`view` は一緒に何か聞かれたときに言える自分の考え
    case defend(against: Int, charge: String, view: String? = nil)
    /// 直前の発言への賛成・反対
    case react(to: Int, agrees: Bool, reason: String)
    /// 人間が自由に書いた言葉への返事。`view` は聞かれたときに言える自分の考え
    case answer(to: Int, view: String)

    /// この発言が名指しする相手
    public var target: Int? {
        switch self {
        case .callForSeer: nil
        case .testify(let clue): clue.target
        case .divination(let result, _): result.target
        case .suspect(let id, _), .trust(let id, _), .defend(let id, _, _), .react(let id, _, _), .answer(let id, _): id
        }
    }

    /// 占い師が名乗って返す場面か
    var invitesSeer: Bool {
        switch self {
        case .callForSeer, .divination: true
        default: false
        }
    }

    /// 直前の発言への返事か（相手が明らかなので、名前を呼ばなくてもよい）
    var isReply: Bool {
        switch self {
        case .defend, .react, .answer: true
        case .callForSeer, .testify, .divination, .suspect, .trust: false
        }
    }

    /// `player` を人狼だと言っている発言か
    func accuses(_ player: Int) -> Bool {
        switch self {
        case .divination(let result, _): result.target == player && result.isWolf
        case .suspect(let id, _): id == player
        case .react(let id, let agrees, _): id == player && !agrees
        default: false
        }
    }

    /// `player` に、言い返したくなることを言っている発言か（怪しい目撃を含む）
    func pressures(_ player: Int) -> Bool {
        if case .testify(let clue) = self { return clue.isSuspicious && clue.target == player }
        return accuses(player)
    }

    /// 相手が挙げた理由。言い返すときに引く
    var charge: String {
        if case .testify(let clue) = self { return clue.what }
        return reason ?? "人狼に違いない"
    }

    static let grudge = "根拠が弱いのに自分を疑ってきた"

    public func mood(of speaker: Player) -> Mood {
        if reason == Self.grudge { return .anger }
        return switch self {
        case .callForSeer, .suspect: .doubt
        case .testify(let clue): clue.isSuspicious ? .doubt : .trust
        case .divination: .seer
        case .trust: .trust
        case .defend: speaker.isHotheaded ? .anger : .sweat
        case .react(_, let agrees, _): agrees ? .trust : .doubt
        case .answer: .reply
        }
    }

    /// 疑う・信じる・返事をする理由
    var reason: String? {
        switch self {
        case .suspect(_, let reason): reason
        case .trust(_, let reason), .react(_, _, let reason): reason
        case .callForSeer, .testify, .divination, .defend, .answer: nil
        }
    }
}

public enum Event: Sendable, Equatable {
    case morning(day: Int, victim: Int?)
    /// 現場の手がかり
    case evidence(Scenario.Trace)
    case speech(player: Int, move: Move, text: String)
    /// 誰が誰に投票したかと、AI がその人を選んだ理由（投票した人ごと）
    case votes([Int: Int], reasons: [Int: String])
    case executed(Int)
    case ended(Team)
}

/// 種を決めれば毎回同じ試合になる乱数（モデルどうしを同じ試合で比べるため）
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
