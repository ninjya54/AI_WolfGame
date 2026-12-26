import SwiftUI
import WerewolfCore

/// 始まる前の説明。何が起きたか、誰がいて、どんな関係か
struct IntroView: View {
    let state: GameState

    var body: some View {
        let role = state.roles[GameSession.playerID] ?? .villager
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(state.scenario.title).font(.title.weight(.black)).accessibilityAddTraits(.isHeader)
                    Text(state.scenario.opening).font(.body).lineSpacing(5)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("あなたの役職は「\(role.rawValue)」").font(.headline.weight(.black))
                    Text(role.guide).font(.subheadline)
                }
                .foregroundStyle(Palette.deep)
                .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(Palette.ink, in: .rect(cornerRadius: 16))
                section("その場にいた人") {
                    ForEach(state.players) { player in
                        let part = state.scenario.part(of: player.id)
                        HStack(spacing: 12) {
                            FigureView(player: player).frame(width: 66).offset(y: 6).frame(width: 52, height: 52)
                                .background(Look.color(of: player.id)).clipShape(.circle)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(player.name + (player.id == GameSession.playerID ? "（あなた）" : "") + "・" + part.title)
                                    .font(.subheadline.weight(.black)).foregroundStyle(Look.color(of: player.id))
                                Text((player.profile.isEmpty ? "" : player.profile + "。") + part.intro).font(.subheadline)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                section("人と人の関係") {
                    let ties = state.scenario.ties(among: state.players.map(\.id))
                    if ties.isEmpty { Text("全員が、今日初めて会った人どうしです。").font(.subheadline) }
                    ForEach(ties, id: \.text) { tie in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(state.name(tie.first))と\(state.name(tie.second))").font(.subheadline.weight(.black))
                            Text(state.text(of: tie)).font(.subheadline)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                section("話し合いのしかた") {
                    Text("毎朝、一人ひとりが昨夜見たことを話せます。ただし、人狼と狂人は嘘をつくことがあります。現場の手がかりも、外れていることがあります。話の食い違いや言い訳から、人狼を見つけてください。")
                        .font(.subheadline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        }
        .foregroundStyle(Palette.ink)
        .accessibilityIdentifier("intro")
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline).foregroundStyle(Palette.soft).accessibilityAddTraits(.isHeader)
            content()
        }
    }
}
