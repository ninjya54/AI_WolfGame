import Testing
@testable import WerewolfCore

private func roles(wolf: Int = 3) -> [Int: Role] {
    var roles: [Int: Role] = [0: .villager, 1: .villager, 2: .seer, 3: .werewolf, 4: .possessed]
    roles[3] = roles[wolf]
    roles[wolf] = .werewolf
    return roles
}

@Suite struct GameTests {
    private let state = GameState(players: Player.sampleCast, roles: roles())

    @Test func winnerFollowsTheNumberOfWolves() {
        #expect(state.winner == nil)
        #expect(state.applying(.executed(3)).winner == .village)
        let three = state.applying(.executed(0)).applying(.morning(day: 2, victim: 1))
        #expect(three.winner == nil)
        #expect(three.applying(.executed(2)).winner == .werewolf)
    }

    @Test func topVotedPicksTheMajority() {
        var random = SeededGenerator(seed: 1)
        #expect(GameState.topVoted([0: 3, 1: 3, 2: 0, 3: 0, 4: 3], using: &random) == 3)
        #expect(GameState.topVoted([:], using: &random) == nil)
    }

    @Test func claimantIsFakeOnceTheAccusedDiesAndTheGameGoesOn() {
        let claimed = state.applying(.morning(day: 1, victim: nil))
            .applying(.speech(player: 4, move: .divination(.init(target: 0, isWolf: true), isFirstClaim: true), text: ""))
        #expect(Strategy(state: claimed, viewer: 1, impressions: [:]).trust(in: 4) == 0.8)
        #expect(Strategy(state: claimed, viewer: 0, impressions: [:]).trust(in: 4) == 0)
        #expect(Strategy(state: claimed.applying(.executed(0)), viewer: 1, impressions: [:]).trust(in: 4) == 0)
    }

    /// 多くの種で最後まで進み、死者は話さず、占い師は本当の結果だけを言う
    @Test func everySeedFinishesWithConsistentPlay() async throws {
        var wins: [Team: Int] = [:]
        for seed in 0..<300 {
            var speakers: [(Int, [Int])] = []
            let end = try await GameRunner(scenario: Scenario.all[seed % Scenario.all.count], seed: UInt64(seed)).run { state, speaker, move in
                speakers.append((speaker.id, state.alive))
                #expect(move.target != speaker.id)
                if state.roles[speaker.id] == .seer, case .divination(let result, _) = move {
                    #expect(result.isWolf == (state.roles[result.target] == .werewolf))
                }
                return ""
            }
            #expect(speakers.allSatisfy { $0.1.contains($0.0) })
            #expect(end.day <= 2)
            wins[try #require(end.winner), default: 0] += 1
        }
        print("wins:", wins)
        // どちらかが一方的に勝つ設定になっていないか
        #expect(wins[.village, default: 0] > 60)
        #expect(wins[.werewolf, default: 0] > 60)
    }

    /// 同じ人が同じ理由を一日に二度言わない。自分も投票した相手への投票を責めない
    @Test func reasonsAreNotRepeatedOrHypocritical() async throws {
        for seed in 0..<100 {
            _ = try await GameRunner(seed: UInt64(seed)).run { state, speaker, move in
                if let reason = move.reason {
                    let said = state.today.filter { $0.player == speaker.id && $0.move.target == move.target }
                    #expect(!said.contains { $0.move.reason == reason && $0.move.accuses(move.target!) })
                }
                for case .votes(let votes, _) in state.events {
                    guard let mine = votes[speaker.id] else { continue }
                    #expect(move.reason?.contains("\(state.name(mine))に投票していた") != true)
                }
                return ""
            }
        }
    }

    @Test func sameSeedGivesTheSameGameWhateverIsSaid() async throws {
        func moves(_ text: String) async throws -> [Move] {
            var moves: [Move] = []
            _ = try await GameRunner(seed: 7).run { _, _, move in moves.append(move); return text }
            return moves
        }
        #expect(try await moves("あ") == moves("い"))
    }
}

@Suite struct SpeechTests {
    private let state = GameState(players: Player.sampleCast, roles: roles())
        .applying(.morning(day: 1, victim: nil))

    /// AI に渡す文章は、役職が違っても同じ（秘密が漏れない）
    @Test func promptDoesNotDependOnSecretRoles() {
        let other = GameState(players: Player.sampleCast, roles: roles(wolf: 0)).applying(.morning(day: 1, victim: nil))
        let move = Move.suspect(3, reason: "x")
        let speaker = Player.sampleCast[0]
        #expect(SpeechPrompt.instruction(state, speaker: speaker, move: move)
            == SpeechPrompt.instruction(other, speaker: speaker, move: move))
        #expect(SpeechPrompt.log(state) == SpeechPrompt.log(other))
    }

    @Test func cleaningRemovesHeadingsAndQuotes() {
        #expect(SpeechCheck.cleaned("アカリ：「怪しいよ」\n説明", speaker: Player.sampleCast[0]) == "怪しいよ")
        #expect(SpeechCheck.cleaned(" \n", speaker: Player.sampleCast[0]) == "")
    }

    /// 名乗りと結果は全員分、コードの文で必ずはっきり言う
    @Test(arguments: CastMember.all.enumerated().map { Player(id: $0.offset == 3 ? 3 : 0, name: "ハル", member: $0.element) } + [Player(id: 5, name: "ハル", persona: "")])
    func announcementAlwaysStatesClaimAndResult(speaker: Player) {
        let target = speaker.id == 3 ? 0 : 3
        func line(_ isWolf: Bool, first: Bool) -> String? {
            SpeechPrompt.announcement(state, speaker: speaker, move: .divination(.init(target: target, isWolf: isWolf), isFirstClaim: first))
        }
        #expect(line(true, first: true)?.contains("占い師") == true)
        #expect(line(true, first: true)?.contains("\(state.name(target))は人狼") == true)
        #expect(line(true, first: false) != line(false, first: false))
        #expect(SpeechPrompt.announcement(state, speaker: speaker, move: .callForSeer) == nil)
    }

    /// 占い結果に添える一言が、結果に触れて食い違わないようにする
    @Test func remarkMustNotTouchTheResult() {
        let move = Move.divination(.init(target: 3, isWolf: false), isFirstClaim: true)
        #expect(SpeechCheck.problems(in: "ミオは人狼かもね", move: move, state: state) == [.touchesResult])
        #expect(SpeechCheck.problems(in: "みんな、信じてほしいな！", move: move, state: state) == [])
    }

    @Test func writerRetriesOnceThenUsesTheFixedLine() async throws {
        let speaker = Player.sampleCast[0]
        var prompts: [String] = []
        let written = try await SpeechWriter.write(state, speaker: speaker, move: .suspect(3, reason: nil)) { _, prompt in
            prompts.append(prompt)
            return "怪しい人がいる"
        }
        #expect(prompts.count == 2)
        #expect(prompts[1].contains("怪しい人がいる"))
        #expect(written.isFixed)
        #expect(written.text == SpeechPrompt.fallback(state, speaker: speaker, move: .suspect(3, reason: nil)))

        let result = Move.divination(.init(target: 3, isWolf: true), isFirstClaim: true)
        let claim = try await SpeechWriter.write(state, speaker: speaker, move: result) { _, _ in "信じてね！" }
        #expect(claim.text == SpeechPrompt.announcement(state, speaker: speaker, move: result)! + "信じてね！")
    }

    @Test func findsClaimsConfessionsAndRepetition() {
        let move = Move.suspect(3, reason: "")
        func check(_ text: String) -> [SpeechCheck.Problem] { SpeechCheck.problems(in: text, move: move, state: state) }
        #expect(check("俺が占い師だ、ミオは怪しい").contains(.unwantedClaim))
        #expect(check("私は人狼です。ミオもね").contains(.confession))
        #expect(check("あたしは人狼だよ。ミオもね").contains(.confession))
        #expect(check("ボクが占い師だよ、ミオは怪しい").contains(.unwantedClaim))
        #expect(!check("俺は人狼じゃない、ミオこそ怪しい").contains(.confession))
        #expect(!check("僕が人狼だなんて、冗談だろう？ミオ").contains(.confession))
        #expect(!check("俺は人狼じゃねえ、ミオ").contains(.confession))
        #expect(!check("うちは人狼やないで、ミオ").contains(.confession))
        #expect(check("怪しい人がいる") == [.missingTarget])
        #expect(SpeechCheck.problems(in: "わしは人狼ではないぞ", move: .defend(against: 3, charge: ""), state: state) == [])
        let said = state.applying(.speech(player: 0, move: move, text: "ミオがどうも怪しいと思うな"))
        #expect(SpeechCheck.problems(in: "ミオがどうも怪しいと思うな！", move: move, state: said) == [.repetition])
    }

    @Test func fallbackPassesItsOwnCheck() {
        for move: Move in [.callForSeer, .testify(Clue(target: 3, isSuspicious: true, what: "廊下にいた", excuse: "")), .suspect(3, reason: ""), .trust(3, reason: ""), .defend(against: 3, charge: ""), .react(to: 3, agrees: false, reason: ""), .answer(to: 3, view: "")] {
            #expect(SpeechCheck.problems(in: SpeechPrompt.fallback(state, speaker: Player.sampleCast[0], move: move), move: move, state: state) == [])
        }
    }
}

@Suite struct MoodTests {
    private let akari = Player.sampleCast[0]
    private let takeru = Player.sampleCast[4]

    @Test func moodFollowsTheMoveAndTemper() {
        #expect(Move.defend(against: 1, charge: "").mood(of: akari) == .sweat)
        #expect(Move.defend(against: 1, charge: "").mood(of: takeru) == .anger)
        #expect(Move.suspect(1, reason: Move.grudge).mood(of: akari) == .anger)
        #expect(Move.suspect(1, reason: nil).mood(of: akari) == .doubt)
        #expect(Move.react(to: 1, agrees: false, reason: "").mood(of: takeru) == .doubt)
        #expect(Move.trust(1, reason: "").mood(of: takeru) == .trust)
        #expect(Move.divination(.init(target: 1, isWolf: true), isFirstClaim: true).mood(of: takeru) == .seer)
    }
}

@Suite struct ScenarioTests {
    private let me = Player(id: 5, name: "ハル", persona: "")

    /// どの 5 人・どの人狼でも、当たりの手がかりと外れの手がかりがある
    @Test(arguments: Scenario.all.map(\.id))
    func dataIsComplete(id: String) throws {
        let scenario = try #require(Scenario.all.first { $0.id == id })
        #expect(scenario.parts.count == 6)
        #expect(scenario.parts.prefix(5).allSatisfy { !$0.acting.isEmpty && $0.title.count <= 7 })
        #expect(scenario.sightings.count >= 6 && scenario.alibis.count >= 5)
        #expect(scenario.sightings.allSatisfy { $0.excuse.hasSuffix("だけ") })
        #expect(scenario.ties.allSatisfy { $0.first != $0.second && (0...5).contains($0.first) && (0...5).contains($0.second) })
        for absent in 0...5 {
            let present = Set(0...5).subtracting([absent])
            for wolf in present {
                let usable = scenario.traces.filter { (2...4).contains(present.intersection($0.fits).count) }
                #expect(usable.contains { $0.fits.contains(wolf) })
                #expect(usable.contains { !$0.fits.contains(wolf) })
            }
        }
    }

    @Test func idsAreUniqueAndThereAreEnough() {
        #expect(Set(Scenario.all.map(\.id)).count == Scenario.all.count)
        #expect(Scenario.all.count >= 10)
    }

    /// 背景には全員の立場を入れ、いない人の関係は入れない。内心は、本人のセリフの指示にだけ入れる
    @Test func backgroundIsPublicAndActingIsPrivate() {
        let players = [1, 2, 3, 4].map { Player.sampleCast[$0] } + [me]
        let state = GameState(scenario: .inn, players: players, roles: [1: .villager, 2: .villager, 3: .seer, 4: .werewolf, 5: .possessed])
        let background = SpeechPrompt.background(state)
        #expect(background.contains("ハル：") && background.contains("ミオとタケル"))
        #expect(!background.contains("アカリ"))
        let acting = Scenario.inn.part(of: 3).acting
        #expect(!background.contains(acting))
        #expect(SpeechPrompt.instruction(state, speaker: players[2], move: .callForSeer).contains(acting))
    }

    /// 村人と占い師は一日に一度だけ、自分以外の生きている人について話す
    @Test func everyoneTestifiesOnceADayAboutSomeoneElse() async throws {
        for seed in 0..<100 {
            let end = try await GameRunner(scenario: Scenario.all[seed % Scenario.all.count], seed: UInt64(seed)).run { _, _, _ in "" }
            for day in 1...end.day {
                let witnesses = end.testimonies.filter { $0.day == day }
                #expect(Set(witnesses.map(\.witness)).count == witnesses.count)
                #expect(witnesses.allSatisfy { $0.witness != $0.clue.target })
            }
            #expect(end.testimonies.count >= 3)
            #expect(end.evidence.count <= 1)
        }
    }

    /// 怪しい目撃をされた人は、その場面に合った言い訳で返す
    @Test func theAccusedAnswersWithTheExcuse() {
        let clue = Clue(target: 0, isSuspicious: true, what: "帳場にいた", excuse: "水をもらっただけ")
        let state = GameState(players: Player.sampleCast, roles: roles()).applying(.morning(day: 1, victim: nil))
            .applying(.speech(player: 3, move: .testify(clue), text: ""))
        let move = Strategy(state: state, viewer: 0, impressions: [:]).reply(isRemark: false)
        #expect(move == .defend(against: 3, charge: "帳場にいた"))
        #expect(SpeechPrompt.content(of: move!, in: state, speaker: Player.sampleCast[0]).contains("水をもらっただけ"))
        #expect(SpeechPrompt.fallback(state, speaker: Player.sampleCast[0], move: move!).contains("水をもらっただけ"))
    }

    /// 占い師は、自分が人狼ではないと占った相手を、何を言われても疑わない
    @Test func seerNeverVotesForSomeoneClearedByOwnResult() async throws {
        for seed in 0..<200 {
            let end = try await GameRunner(seed: UInt64(seed)).run { _, _, _ in "" }
            let seer = end.roles.first { $0.value == .seer }!.key
            let cleared = end.claims.first { $0.player == seer }?.results.filter { !$0.isWolf }.map(\.target) ?? []
            guard case .votes(let votes, _) = end.events.first(where: { if case .votes = $0 { true } else { false } }), let vote = votes[seer] else { continue }
            // 1 日目に占った結果は、1 日目の投票の前に出ている
            #expect(cleared.first != vote)
        }
    }

    @Test func relationIsMentionedOncePerTarget() {
        let state = GameState(scenario: .inn, players: Player.sampleCast, roles: roles())
        let mio = Player.sampleCast[3]
        #expect(SpeechPrompt.instruction(state, speaker: mio, move: .suspect(4, reason: "x")).contains("タケルとは「10年"))
        let said = state.applying(.speech(player: 3, move: .trust(4, reason: "x"), text: ""))
        #expect(!SpeechPrompt.instruction(said, speaker: mio, move: .suspect(4, reason: "x")).contains("間柄"))
        #expect(!SpeechPrompt.instruction(state, speaker: mio, move: .suspect(0, reason: "x")).contains("間柄"))
    }

    /// 印象がどれだけ悪くても、話に出ていない人より、話し合いで疑われた人に投票する。弁解に納得すれば疑いは下がる
    @Test func votesFollowTheDiscussion() {
        func say(_ state: GameState, _ player: Int, _ move: Move) -> GameState {
            state.applying(.speech(player: player, move: move, text: ""))
        }
        func judge(_ state: GameState) -> Strategy { Strategy(state: state, viewer: 1, impressions: [4: 0.3]) }
        let morning = GameState(players: Player.sampleCast, roles: roles()).applying(.morning(day: 1, victim: nil))
        #expect(judge(morning).mostSuspicious()?.player == 4)
        let accused = say(morning, 0, .suspect(2, reason: nil))
        #expect(judge(accused).mostSuspicious()?.player == 2)
        let defended = say(accused, 2, .defend(against: 0, charge: ""))
        let convinced = say(defended, 3, .react(to: 2, agrees: true, reason: ""))
        let doubted = say(defended, 3, .react(to: 2, agrees: false, reason: ""))
        #expect(judge(convinced).opinion(of: 2).score < judge(accused).opinion(of: 2).score)
        #expect(judge(doubted).opinion(of: 2).score > judge(accused).opinion(of: 2).score)
    }

    /// AI の投票には必ず理由が付き、「なんとなく」で選ぶことはほとんどない
    @Test func votesHaveReasons() async throws {
        var votesCount = 0
        var hunches = 0
        for seed in 0..<200 {
            let end = try await GameRunner(scenario: Scenario.all[seed % Scenario.all.count], seed: UInt64(seed)).run { _, _, _ in "" }
            for case .votes(let votes, let reasons) in end.events {
                #expect(Set(votes.keys) == Set(reasons.keys))
                votesCount += votes.count
                hunches += reasons.values.count { $0.hasSuffix("気がする") }
            }
        }
        #expect(hunches * 50 < votesCount)
    }

    /// 自分の見たことと食い違う話をした人は、疑わしくなる
    @Test func contradictingWitnessIsSuspected() {
        func clue(_ isSuspicious: Bool) -> Clue { Clue(target: 0, isSuspicious: isSuspicious, what: "x\(isSuspicious)", excuse: "") }
        let one = GameState(players: Player.sampleCast, roles: roles()).applying(.morning(day: 1, victim: nil))
            .applying(.speech(player: 3, move: .testify(clue(true)), text: ""))
        let two = one.applying(.speech(player: 1, move: .testify(clue(false)), text: ""))
        let opinion = Strategy(state: two, viewer: 1, impressions: [:]).opinion(of: 3)
        #expect(opinion.score > Strategy(state: one, viewer: 1, impressions: [:]).opinion(of: 3).score)
        #expect(opinion.reason.contains("食い違う"))
    }
}

@Suite struct ConversationTests {
    private let me = Player(id: 5, name: "ハル", persona: "")
    private var players: [Player] { Array(Player.sampleCast.prefix(4)) + [me] }
    private func speeches(_ state: GameState) -> [(player: Int, move: Move, text: String)?] {
        state.events.map { if case .speech(let player, let move, let text) = $0 { (player, move, text) } else { nil } }
    }

    /// 名指しで怪しまれた人は、必ずすぐ次に答える。返事は必ず直前に話した人へのもの
    @Test func theAccusedAnswersRightAway() async throws {
        for seed in 0..<200 {
            let end = try await GameRunner(scenario: Scenario.all[seed % Scenario.all.count], seed: UInt64(seed)).run { state, speaker, move in
                // 関係の文に、名前の印が残っていない
                #expect(!SpeechPrompt.instruction(state, speaker: speaker, move: move).contains("{"))
                return ""
            }
            let all = speeches(end)
            for (index, speech) in all.enumerated() {
                guard let speech else { continue }
                if speech.move.isReply { #expect(all[index - 1]?.player == speech.move.target) }
                // 返事への反対には、もう言い返さなくてよい。疑われて占い師だと名乗るのも答えのうち
                if let target = speech.move.target, speech.move.pressures(target), !speech.move.isReply {
                    let next = try #require(all[index + 1])
                    #expect(next.player == target && (next.move.isReply || next.move.invitesSeer))
                }
            }
        }
    }

    /// 人間が話すと、すぐ次に AI が返す。疑われた人間には、すぐ番が来る
    @Test func humanIsAlwaysAnswered() async throws {
        var answers = 0
        for seed in 0..<200 {
            var random = SeededGenerator(seed: UInt64(seed))
            let seat = HumanSeat(
                id: 5, act: { _, options in options.randomElement(using: &random).map { ($0, "どう思う？") } },
                vote: { $0.alive.first { $0 != 5 }! }, night: { $1[0] })
            let end = try await GameRunner(players: players, seed: UInt64(seed)).run(human: seat, speak: { _, _, _ in "" })
            let all = speeches(end)
            for (index, speech) in all.enumerated() {
                guard let speech else { continue }
                if speech.player == 5 {
                    let next = try #require(all[index + 1])
                    #expect(next.player != 5 && (next.move.target == 5 || next.move.invitesSeer))
                    if case .answer = next.move { answers += 1 }
                } else if speech.move.pressures(5), !speech.move.isReply {
                    #expect(all[index + 1]?.player == 5)
                }
            }
        }
        #expect(answers > 100)
    }

    /// 返事の指示には、何に返すのかが入る
    @Test func replyPromptQuotesWhatWasSaid() {
        let state = GameState(players: players, roles: [:]).applying(.morning(day: 1, victim: nil))
            .applying(.speech(player: 5, move: .trust(2, reason: ""), text: "レイは信じます。昨夜は寒かったね？"))
        let move = Strategy(state: state, viewer: 2, impressions: [:]).reply(isRemark: true)!
        let prompt = SpeechPrompt.instruction(state, speaker: players[2], move: move)
        #expect(!prompt.contains("いちばん怪しい"))
        let asked = state.applying(.speech(player: 5, move: .suspect(2, reason: nil), text: "レイが怪しいと思います。誰が怪しい？"))
        let answer = Strategy(state: asked, viewer: 2, impressions: [:]).reply(isRemark: true)!
        #expect(SpeechPrompt.instruction(asked, speaker: players[2], move: answer).contains("いちばん怪しいと思うのは"))
        #expect(prompt.contains("ハル「レイは信じます。昨夜は寒かったね？」") && prompt.contains("ハルに面と向かって返事"))
    }
}

@Suite struct CastTests {
    /// 点検は名前を文字の並びで探すので、名前がほかの名前の一部だと取り違える
    @Test func namesAreNeverPartOfAnotherName() {
        let names = CastMember.Gender.allCases.flatMap { gender in CastMember.Age.allCases.flatMap { CastMember.names(gender, $0) } }
        for name in names { #expect(names.count { $0.contains(name) } == 1, "\(name)") }
        #expect(names.allSatisfy { $0.count <= 4 })
        #expect(CastMember.all.map(\.look) == Array(CastMember.all.indices))
    }

    /// 立場に合う年代で、人・名前・絵が重ならず、前回の人は出ない。名前の印も残らない
    @Test func everyGameHasFreshAndFittingPeople() {
        var random = SeededGenerator(seed: 3)
        var recent: Set<Int> = []
        var seen: Set<String> = []
        for round in 0..<600 {
            let scenario = Scenario.all[round % Scenario.all.count]
            let cast = Player.cast(for: scenario, guest: "リ", avoiding: recent, using: &random)
            #expect(cast.count == 4 && cast.map(\.id) == cast.map(\.id).sorted())
            #expect(Set(cast.map(\.id)).count == 4 && Set(cast.map(\.name)).count == 4)
            let looks = Set(cast.compactMap(\.look))
            #expect(looks.count == 4 && looks.isDisjoint(with: recent))
            for player in cast {
                #expect(!player.name.contains("リ"))
                #expect(scenario.part(of: player.id).ages.contains(CastMember.all[player.look!].age))
            }
            let state = GameState(scenario: scenario, players: cast, roles: [:])
            #expect(!SpeechPrompt.background(state).contains("{"))
            recent = looks
            seen.formUnion(cast.map(\.name))
        }
        #expect(seen.count > 60)
    }
}

@Suite struct HumanTests {
    private let me = Player(id: 5, name: "ハル", persona: "")
    private var players: [Player] { Array(Player.sampleCast.prefix(4)) + [me] }

    /// 人間がでたらめに動いても、どの役職でも最後まで進み、頼むべきことだけを頼む
    @Test func everyRoleCanPlayToTheEnd() async throws {
        var seen: Set<Role> = []
        for seed in 0..<300 {
            var random = SeededGenerator(seed: UInt64(seed) &+ 9_999)
            var nights = 0
            let seat = HumanSeat(
                id: me.id,
                act: { state, options in
                    #expect(state.alive.contains(5))
                    #expect(options.allSatisfy { $0.target != 5 && $0.target.map(state.alive.contains) != false || state.roles[5] == .seer })
                    if state.roles[5] == .seer {
                        for case .divination(let result, _) in options {
                            #expect(result.isWolf == (state.roles[result.target] == .werewolf))
                        }
                    }
                    return options.randomElement(using: &random).map { ($0, "うん") }
                },
                vote: { state in
                    #expect(state.alive.contains(5))
                    return state.alive.filter { $0 != 5 }.randomElement(using: &random)!
                },
                night: { state, candidates in
                    nights += 1
                    #expect([.seer, .werewolf].contains(state.roles[5]!))
                    #expect(!candidates.contains(5))
                    return candidates.randomElement(using: &random)!
                })
            var shown: [GameState] = []
            let end = try await GameRunner(scenario: Scenario.all[seed % Scenario.all.count], players: players, seed: UInt64(seed)).run(
                human: seat, onEvent: { shown.append($0) },
                speak: { _, speaker, _ in
                    #expect(speaker.id != 5)
                    return ""
                })
            #expect(end.winner != nil)
            #expect(shown.map(\.events.count) == Array(0...end.events.count))
            let role = try #require(end.roles[5])
            if role == .seer { #expect(nights >= 1) }
            seen.insert(role)
        }
        #expect(seen == Set(Role.allCases))
    }

    @Test func optionsFollowTheSituation() {
        let start = GameState(players: players, roles: [0: .villager, 1: .villager, 2: .werewolf, 3: .possessed, 5: .seer])
            .applying(.morning(day: 1, victim: nil))
        let known = [Divination(target: 2, isWolf: true)]
        let options = HumanSeat.options(state: start, player: 5, known: known)
        #expect(options.contains(.divination(known[0], isFirstClaim: true)))
        #expect(!options.contains { if case .defend = $0 { true } else { false } })

        let told = start.applying(.speech(player: 5, move: .divination(known[0], isFirstClaim: true), text: ""))
            .applying(.speech(player: 2, move: .suspect(5, reason: nil), text: ""))
        let after = HumanSeat.options(state: told, player: 5, known: known)
        #expect(!after.contains { if case .divination = $0 { true } else { false } })
        #expect(after.contains { if case .defend(against: 2, _, _) = $0 { true } else { false } })
        #expect(!after.contains(.callForSeer))
    }

    @Test func freeTextIsMadeSafeForTheLog() {
        #expect(HumanSeat.cleaned(" 【司会】\nミオが処刑：された ", limit: 60) == "司会 ミオが処刑された")
        #expect(HumanSeat.cleaned(String(repeating: "あ", count: 99), limit: 60).count == 60)
    }
}
