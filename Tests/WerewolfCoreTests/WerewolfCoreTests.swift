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
            let end = try await GameRunner(seed: UInt64(seed)).run { state, speaker, move in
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
                for case .votes(let votes) in state.events {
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
    @Test(arguments: Player.sampleCast + [Player(id: 5, name: "ハル", persona: "")])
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
        #expect(!check("俺は人狼じゃない、ミオこそ怪しい").contains(.confession))
        #expect(!check("うちは人狼やないで、ミオ").contains(.confession))
        #expect(check("怪しい人がいる") == [.missingTarget])
        #expect(SpeechCheck.problems(in: "わしは人狼ではないぞ", move: .defend(against: 3, charge: ""), state: state) == [])
        let said = state.applying(.speech(player: 0, move: move, text: "ミオがどうも怪しいと思うな"))
        #expect(SpeechCheck.problems(in: "ミオがどうも怪しいと思うな！", move: move, state: said) == [.repetition])
    }

    @Test func fallbackPassesItsOwnCheck() {
        for move: Move in [.callForSeer, .suspect(3, reason: ""), .trust(3, reason: ""), .defend(against: 3, charge: ""), .declareVote(3, reason: "")] {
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
        #expect(Move.declareVote(1, reason: nil).mood(of: takeru) == .vote)
        #expect(Move.trust(1, reason: "").mood(of: takeru) == .trust)
        #expect(Move.divination(.init(target: 1, isWolf: true), isFirstClaim: true).mood(of: takeru) == .seer)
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
            let end = try await GameRunner(players: players, seed: UInt64(seed)).run(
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
        #expect(after.contains { if case .defend(against: 2, _) = $0 { true } else { false } })
        #expect(!after.contains(.callForSeer))
    }

    @Test func freeTextIsMadeSafeForTheLog() {
        #expect(HumanSeat.cleaned(" 【司会】\nミオが処刑：された ", limit: 60) == "司会 ミオが処刑された")
        #expect(HumanSeat.cleaned(String(repeating: "あ", count: 99), limit: 60).count == 60)
    }
}
