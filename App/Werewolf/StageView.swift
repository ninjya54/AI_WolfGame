import SwiftUI
import WerewolfCore

struct Backdrop: View {
    var body: some View {
        Canvas { context, size in
            context.translateBy(x: 0, y: size.height * 0.64)
            context.scaleBy(x: size.width / 400, y: size.height * 0.36 / 120)
            context.fill(
                Path(vector: "M0 60L30 60L52 36L74 60H100V44L122 22L144 44V66H250V50L276 24L302 50V62H340L360 42L380 62H400V120H0Z"),
                with: .color(Color(0xA8475A)))
            context.fill(Path(vector: "M0 84Q120 58 220 84Q320 104 400 76V120H0Z"), with: .color(Color(0x74305A)))
        }
        .background(Palette.sky)
        .accessibilityHidden(true)
    }
}

/// いまの場面の絵。話している人を大きく、相手を右に小さく出す
struct StageView: View {
    let state: GameState

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack(alignment: .bottom) {
                Backdrop()
                switch state.events.last {
                case .speech(let player, let move, _): speech(player, move, size)
                case .votes(let votes, let reasons): self.votes(votes, reasons)
                case .executed(let id), .morning(_, let id?): solo(id, size, illustrated: true)
                case .ended: ending
                case .morning, .evidence: group(state.alive)
                case nil: solo(GameSession.playerID, size, illustrated: false)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .clipped()
        .accessibilityElement(children: .combine)
    }

    private func speech(_ id: Int, _ move: Move, _ size: CGSize) -> some View {
        let mood = move.mood(of: state.players.first { $0.id == id } ?? state.players[0])
        let width = min(size.width * 0.66, size.height * 0.84)
        let shift = move.target == nil ? 0 : -size.width * 0.16
        return ZStack(alignment: .bottom) {
            Circle().fill(Look.color(of: id)).frame(width: width * 0.88).offset(x: shift, y: -width * 0.24)
            FigureView(player: state.player(id), mood: mood).frame(width: width).offset(x: shift)
            MoodMark(mood: mood).frame(width: width * 0.32).offset(x: shift + width * 0.36, y: -width * 0.8)
                .id(state.events.count).transition(.scale(scale: 0.4).combined(with: .opacity))
            if let target = move.target {
                VStack(spacing: 4) {
                    Text(move.label).font(.subheadline.weight(.black)).foregroundStyle(Palette.deep)
                        .padding(.horizontal, 12).padding(.vertical, 3).background(Palette.ink, in: .capsule)
                    FigureView(player: state.player(target)).frame(width: width * 0.48)
                        .overlay(alignment: .bottom) { 
                            Text(state.name(target)).font(.subheadline.weight(.bold)).padding(.horizontal, 10)
                                .background(Palette.deep, in: .capsule).padding(.bottom, 6)
                        }
                }
                .offset(x: size.width * 0.32)
            }
        }
        .animation(.spring(duration: 0.3), value: state.events.count)
    }

    private func solo(_ id: Int, _ size: CGSize, illustrated: Bool) -> some View {
        let width = min(size.width * 0.66, size.height * 0.84)
        return ZStack(alignment: .bottom) {
            Circle().fill(Look.color(of: id)).frame(width: width * 0.88).offset(y: -width * 0.24)
            FigureView(player: state.player(id), isIllustrated: illustrated).frame(width: width)
        }
    }

    private func group(_ ids: [Int]) -> some View {
        HStack(spacing: -24) { ForEach(ids, id: \.self) { FigureView(player: state.player($0)) } }.padding(.horizontal, 8)
    }

    private func votes(_ votes: [Int: Int], _ reasons: [Int: String]) -> some View {
        ZStack {
            VStack { Spacer(); group(state.alive) }
            Palette.deep.opacity(0.78)
            VStack(spacing: 8) {
                ForEach(votes.sorted { $0.key < $1.key }, id: \.key) { voter, target in
                    VStack(spacing: 0) {
                        HStack {
                            Text(state.name(voter)).foregroundStyle(Look.color(of: voter)).frame(maxWidth: .infinity, alignment: .trailing)
                            Image(systemName: "arrow.right").accessibilityLabel("から")
                            Text(state.name(target)).foregroundStyle(Look.color(of: target)).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if let reason = reasons[voter] {
                            Text(reason).font(.caption).foregroundStyle(Palette.ink).multilineTextAlignment(.center)
                                .lineLimit(2).minimumScaleFactor(0.7).padding(.horizontal, 16)
                        }
                    }
                }
            }
            .font(.headline)
        }
    }

    /// 決着したので、全員の素顔と役職を見せる
    private var ending: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(state.players) { player in
                VStack(spacing: 2) {
                    FigureView(player: player, isIllustrated: true)
                    Text(player.name).font(.caption.weight(.bold))
                    Text(state.roles[player.id]?.rawValue ?? "").font(.caption.weight(.black))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(state.roles[player.id] == .werewolf ? Color(0xF0202E) : Palette.deep, in: .capsule)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 6).padding(.bottom, 10)
        .background(alignment: .bottom) { Palette.deep.opacity(0.6).frame(height: 62) }
    }
}

extension Move {
    var label: String {
        switch self {
        case .callForSeer: "呼びかけ"
        case .testify: "証言"
        case .divination: "占い"
        case .suspect: "疑う"
        case .trust: "信じる"
        case .defend: "言い返す"
        case .react(_, let agrees, _): agrees ? "賛成" : "反対"
        case .answer: "返事"
        }
    }
}
