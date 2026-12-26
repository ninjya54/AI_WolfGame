import SwiftUI
import WerewolfCore

nonisolated extension Mood {
    var label: String {
        switch self {
        case .anger: "怒り"
        case .sweat: "焦り"
        case .doubt: "疑い"
        case .trust: "信頼"
        case .seer: "占い"
        case .vote: "投票"
        }
    }

    /// 目と口の線
    var face: String {
        switch self {
        case .anger: "M72 92L90 100M128 92L110 100M83 106V108M117 106V108"
        case .sweat: "M74 94L88 88M126 94L112 88M82 102V104M118 102V104M92 126Q100 120 108 126"
        case .doubt: "M72 98H90M110 98H128M82 104V106M118 104V106"
        case .trust: "M74 104Q82 94 90 104M110 104Q118 94 126 104M90 122Q100 131 110 122"
        case .seer, .vote: Self.calmFace
        }
    }

    static let calmFace = "M82 98V106M118 98V106"
}

struct FigureView: View {
    let player: Player
    var mood: Mood?
    var isIllustrated = false

    var body: some View {
        let look = Look.of(player.look)
        let color = Look.color(of: player.id)
        let line = isIllustrated ? Palette.background : Palette.ink
        Canvas { context, size in
            context.scaleBy(x: size.width / 200, y: size.height / 220)
            func draw(_ parts: [(Look.Part, String)]) {
                for (part, data) in parts {
                    let path = Path(vector: data)
                    switch part {
                    case .hair: context.fill(path, with: .color(isIllustrated ? look.hair : Palette.deep))
                    case .clothes: context.fill(path, with: .color(isIllustrated ? look.clothes : Palette.deep))
                    case .accent:
                        context.fill(path, with: .color(color))
                        context.stroke(path, with: .color(Palette.deep), lineWidth: 1)
                    case .glasses: context.stroke(path, with: .color(line), lineWidth: 3)
                    }
                }
            }
            let skin = isIllustrated ? look.skin : Palette.deep
            draw(look.back)
            draw([(.clothes, "M16 224C18 174 58 166 82 154H118C142 166 182 174 184 224Z")])
            context.fill(Path(vector: "M84 134H116V158Q100 172 84 158Z"), with: .color(skin))
            draw(look.body)
            context.fill(Path(vector: "E100 98 43 50"), with: .color(skin))
            draw(look.front.filter { $0.0 != .glasses })
            context.stroke(
                Path(vector: mood?.face ?? Mood.calmFace), with: .color(line),
                style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            draw(look.front.filter { $0.0 == .glasses })
        }
        .aspectRatio(200 / 220, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct MoodMark: View {
    let mood: Mood

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            func fill(_ data: String, _ color: Color) { context.fill(Path(vector: data), with: .color(color)) }
            func line(_ data: String, _ color: Color, _ width: CGFloat) {
                context.stroke(
                    Path(vector: data), with: .color(color),
                    style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            func edged(_ data: String, _ color: Color) {
                line(data, Palette.ink, 8)
                fill(data, color)
            }
            switch mood {
            case .anger:
                let vein = "M40 16V28Q40 40 28 40H16M60 16V28Q60 40 72 40H84M84 60H72Q60 60 60 72V84M16 60H28Q40 60 40 72V84"
                line(vein, Palette.ink, 20)
                line(vein, Color(0xF0202E), 11)
            case .sweat:
                edged("M36 14C54 42 58 50 58 60C58 88 14 88 14 60C14 50 20 40 36 14Z", Color(0x58C4FF))
                edged("M76 40C86 56 90 62 90 70C90 88 62 88 62 70C62 62 66 56 76 40Z", Color(0x58C4FF))
            case .doubt:
                let question = "M28 32C30 8 72 8 72 34C72 52 50 48 50 66M50 86V87"
                line(question, Palette.ink, 24)
                line(question, Color(0x7A34C9), 13)
            case .trust:
                edged("M50 86C10 56 8 40 14 26C24 8 44 14 50 30C56 14 76 8 86 26C92 40 90 56 50 86Z", Color(0xFF6F91))
            case .seer:
                fill("M24 94L32 74H68L76 94Z", Palette.ink)
                edged("E50 46 34 34", Color(0x4BC6C0))
                fill("M50 24L56 40L72 46L56 52L50 68L44 52L28 46L44 40Z", Palette.ink)
            case .vote:
                fill("M28 8H72V50H28Z", Palette.ink)
                line("M38 28L47 38L63 18", Color(0xF0202E), 7)
                edged("M10 48H90V90H10Z", Color(0xB5522F))
                line("M27 57H73", Palette.deep, 6)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
