/// 登場人物の候補。舞台の立場とは別に持ち、試合ごとに組み合わせる
public struct CastMember: Sendable, Equatable {
    public enum Gender: String, Sendable, CaseIterable { case female = "女性", male = "男性" }
    public enum Age: String, Sendable, CaseIterable { case young = "若い", adult = "大人の", elder = "年配の" }

    /// 絵の番号
    public let look: Int
    let gender: Gender
    let age: Age
    let persona: String
    let voice: SeerVoice
    let isHotheaded: Bool

    private init(_ look: Int, _ age: Age, _ gender: Gender, _ persona: String, claim: String, wolf: String, human: String, isHotheaded: Bool = false) {
        self.look = look
        self.gender = gender
        self.age = age
        self.persona = persona
        voice = SeerVoice(claim: claim, wolf: wolf, human: human)
        self.isHotheaded = isHotheaded
    }

    /// 並びは絵の番号と同じ
    public static let all = [
        CastMember(0, .young, .female, "明るく素直。一人称は「私」。語尾は「〜だよ」「〜かな」「〜でしょ」",
                   claim: "私、占い師です！", wolf: "占ったら、◯は人狼だったよ！", human: "占ったら、◯は人狼じゃなかったよ。"),
        CastMember(1, .elder, .male, "物知りな老人。一人称は「わし」。語尾は「〜じゃ」「〜のう」「〜じゃろう」",
                   claim: "わしが占い師じゃ。", wolf: "占うと、◯は人狼じゃった。", human: "占うと、◯は人狼ではなかったわい。"),
        CastMember(2, .young, .male, "冷静で理屈っぽい。一人称は「僕」。語尾は「〜です」「〜でしょう」「〜ませんか」",
                   claim: "僕が占い師です。", wolf: "占いの結果、◯は人狼でした。", human: "占いの結果、◯は人狼ではありませんでした。"),
        CastMember(3, .adult, .female, "おっとりして慎重。一人称は「うち」。関西弁で、語尾は「〜やねん」「〜やろ」「〜へん」",
                   claim: "うちが占い師やねん。", wolf: "占ったら、◯は人狼やったわ。", human: "占ったら、◯は人狼とちゃうかったで。"),
        CastMember(4, .young, .male, "熱血で直球。一人称は「俺」。語尾は「〜だろ」「〜ぜ」「〜かよ」",
                   claim: "俺が占い師だ！", wolf: "占ったら、◯は人狼だった！", human: "占ったら、◯は人狼じゃなかったぜ。", isHotheaded: true),
        CastMember(5, .adult, .female, "面倒見がよく、さばさばしている。一人称は「あたし」。語尾は「〜だね」「〜さ」「〜じゃないか」",
                   claim: "あたしが占い師さ。", wolf: "占ったら、◯は人狼だったんだよ。", human: "占ったら、◯は人狼じゃなかったね。", isHotheaded: true),
        CastMember(6, .elder, .female, "上品でおだやか。一人称は「わたくし」。語尾は「〜ですわ」「〜かしら」「〜ですこと」",
                   claim: "わたくしが占い師ですわ。", wolf: "占いましたら、◯は人狼でしたの。", human: "占いましたら、◯は人狼ではありませんでしたわ。"),
        CastMember(7, .adult, .male, "気さくで冗談好き。一人称は「俺」。語尾は「〜だよな」「〜だって」「〜かもな」",
                   claim: "実は俺、占い師なんだ。", wolf: "占ったら、◯は人狼だったんだよ。", human: "占ったら、◯は人狼じゃなかったよ。"),
        CastMember(8, .young, .female, "口数が少なく、ぶっきらぼう。一人称は「私」。短い文で「〜だと思う」「〜じゃない？」「〜でしょ」と言い切る",
                   claim: "占い師、私。", wolf: "占った。◯は人狼。", human: "占った。◯は人狼じゃない。"),
        CastMember(9, .young, .male, "元気で人なつこい後輩肌。一人称は「俺」。語尾は「〜っす」「〜っすよ」「〜っすか」",
                   claim: "俺、占い師っす！", wolf: "占ったら、◯は人狼だったっす！", human: "占ったら、◯は人狼じゃなかったっす。"),
        CastMember(10, .adult, .male, "気が小さく、ていねい。一人称は「私」。語尾は「〜ですよね」「〜でしょうか」「〜かもしれません」",
                   claim: "あの、私が占い師なんです。", wolf: "占ったら、◯は人狼だったんです。", human: "占ったら、◯は人狼ではなかったんです。"),
        CastMember(11, .elder, .female, "口が達者でせっかち。一人称は「わたし」。語尾は「〜だよ」「〜だねえ」「〜かい」",
                   claim: "占い師はわたしだよ。", wolf: "占ったらね、◯は人狼だったよ。", human: "占ったらね、◯は人狼じゃなかったよ。", isHotheaded: true),
        CastMember(12, .elder, .male, "無口でがんこ。一人称は「俺」。短い文で「〜だ」「〜だな」「〜だろう」と言う",
                   claim: "占い師は俺だ。", wolf: "占った。◯は人狼だ。", human: "占った。◯は人狼ではない。", isHotheaded: true),
        CastMember(13, .adult, .female, "てきぱきして理知的。一人称は「私」。語尾は「〜ですね」「〜べきです」「〜はずです」",
                   claim: "占い師は私です。", wolf: "占った結果、◯は人狼です。", human: "占った結果、◯は人狼ではありません。"),
        CastMember(14, .young, .female, "おしゃれでノリが軽い。一人称は「あたし」。語尾は「〜じゃん」「〜っしょ」「〜だし」",
                   claim: "占い師、あたしなんだけど！", wolf: "占ったら、◯は人狼だったし！", human: "占ったら、◯は人狼じゃなかったよ。"),
        CastMember(15, .young, .male, "内気でやさしい。一人称は「ぼく」。語尾は「〜かも」「〜だよね」「〜かな」",
                   claim: "えっと、ぼくが占い師なんだ。", wolf: "占ったら、◯は人狼だったんだ。", human: "占ったら、◯は人狼じゃなかったよ。"),
        CastMember(16, .adult, .male, "気取っていて芝居がかっている。一人称は「僕」。語尾は「〜なのさ」「〜だろう？」「〜とはね」",
                   claim: "何を隠そう、僕が占い師なのさ。", wolf: "占いによれば、◯は人狼だったよ。", human: "占いによれば、◯は人狼ではなかったよ。"),
        CastMember(17, .adult, .female, "明るく世話好き。一人称は「私」。博多弁で、語尾は「〜ばい」「〜けん」「〜やけど」",
                   claim: "私が占い師ばい。", wolf: "占ったら、◯は人狼やったばい。", human: "占ったら、◯は人狼やなかったばい。"),
        CastMember(18, .elder, .male, "ものしずかな紳士。一人称は「私」。語尾は「〜ですな」「〜でしょうな」「〜ですかな」",
                   claim: "私が占い師なのですよ。", wolf: "占いますと、◯は人狼でしたな。", human: "占いますと、◯は人狼ではありませんでしたな。"),
        CastMember(19, .adult, .male, "声が大きく短気。一人称は「俺」。関西弁で、語尾は「〜やろ」「〜やんけ」「〜やで」",
                   claim: "俺が占い師や！", wolf: "占うたら、◯は人狼やったで！", human: "占うたら、◯は人狼やなかったで。", isHotheaded: true),
        CastMember(20, .young, .female, "活発で負けずぎらい。一人称は「ボク」。語尾は「〜だよ」「〜だもん」「〜だぞ」",
                   claim: "ボクが占い師だよ！", wolf: "占ったら、◯は人狼だったぞ！", human: "占ったら、◯は人狼じゃなかったよ。", isHotheaded: true),
        CastMember(21, .elder, .female, "のんびりして朗らか。一人称は「おら」。東北弁で、語尾は「〜だべ」「〜だなあ」「〜だっぺ」",
                   claim: "おらが占い師だべ。", wolf: "占ったら、◯は人狼だったべ。", human: "占ったら、◯は人狼でねがったよ。"),
    ]

    /// 名前の候補。セリフの点検で名前を探すので、ほかの名前の一部になる名前は入れない
    static func names(_ gender: Gender, _ age: Age) -> [String] {
        switch (gender, age) {
        case (.female, .young): ["アカリ", "ユイ", "ヒナタ", "サクラ", "リコ", "コトネ", "アオイ", "ナナミ", "ホノカ", "モモカ", "ツムギ", "ミユ", "カノン", "イロハ"]
        case (.male, .young): ["タケル", "レイ", "ソラ", "ハヤト", "リク", "カイト", "ユウマ", "ダイチ", "コウタ", "アキラ", "ヒビキ", "トウマ", "ツバサ", "シュン"]
        case (.female, .adult): ["ミオ", "ユリエ", "サオリ", "マユミ", "チヅル", "アヤネ", "シオリ", "トモエ", "ミサト", "ナオコ", "エリカ", "フミカ", "カスミ", "ヨウコ"]
        case (.male, .adult): ["シンジ", "マサト", "ケイスケ", "タクヤ", "ヒロキ", "リョウジ", "ジュンヤ", "コウヘイ", "テツヤ", "セイジ", "カズマ", "ナオキ", "トオル", "ワタル"]
        case (.female, .elder): ["トメ", "キク", "ウメ", "フミエ", "ヨネ", "ハツエ", "シズエ", "チヨ", "ツルエ", "ミツコ", "タエ", "カネコ"]
        case (.male, .elder): ["ゲンジ", "テツオ", "ゴロウ", "キヨシ", "ヨシゾウ", "ハチロウ", "イサム", "タメキチ", "シゲル", "ゼンゾウ", "ツネオ", "トラキチ"]
        }
    }
}

extension Player {
    public init(id: Int, name: String, member: CastMember) {
        self.init(
            id: id, name: name, persona: member.persona, voice: member.voice, isHotheaded: member.isHotheaded,
            look: member.look, profile: member.age.rawValue + member.gender.rawValue)
    }

    /// 舞台の 5 つの立場のうち `count` 個に、合う年代の人と名前を割り当てる
    /// - Parameters:
    ///   - guest: 人間の名前。まぎらわしい名前は付けない
    ///   - recent: 前回出た人の絵の番号。ほかに合う人がいれば選ばない
    public static func cast(
        for scenario: Scenario, count: Int = 4, guest: String = "", avoiding recent: Set<Int> = [],
        using random: inout some RandomNumberGenerator
    ) -> [Player] {
        var players: [Player] = []
        for id in Array(0..<5).shuffled(using: &random).prefix(count) {
            let ages = scenario.part(of: id).ages
            let free = CastMember.all.filter { member in
                ages.contains(member.age) && !players.contains { $0.look == member.look }
            }
            let fresh = free.filter { !recent.contains($0.look) }
            let member = (fresh.isEmpty ? free : fresh).randomElement(using: &random)!
            let name = CastMember.names(member.gender, member.age).filter { name in
                !players.contains { $0.name == name } && (guest.isEmpty || !name.contains(guest) && !guest.contains(name))
            }.randomElement(using: &random)!
            players.append(Player(id: id, name: name, member: member))
        }
        return players.sorted { $0.id < $1.id }
    }

    /// いつも同じ 5 人（テストと、モデルどうしの比較用）
    public static let sampleCast = zip(["アカリ", "ゲンジ", "レイ", "ミオ", "タケル"], CastMember.all).enumerated()
        .map { Player(id: $0.offset, name: $0.element.0, member: $0.element.1) }
}
