import SwiftUI
import WerewolfCore

/// 登場人物の絵。影絵とイラストは同じ形で、塗る色だけが違う
nonisolated struct Look {
    enum Part { case hair, clothes, accent, glasses }

    let color: Color
    let skin: Color
    let hair: Color
    let clothes: Color
    let back: [(Part, String)]
    let body: [(Part, String)]
    let front: [(Part, String)]

    static func of(_ id: Int) -> Look { all.indices.contains(id) ? all[id] : all[all.count - 1] }

    /// 並びは Player.sampleCast の id。最後が人間
    private static let all = [
        Look(color: Color(0xFF9DB0), skin: Color(0xFFD9BF), hair: Color(0x7A3B2A), clothes: Color(0x3F5F9E),
             back: [(.hair, "M128 58C172 40 190 84 170 132C166 146 156 150 158 134C162 106 148 92 126 88Z")],
             body: [(.accent, "M84 158L100 176L116 158L122 190L100 180L78 190Z")],
             front: [(.hair, "M57 104C50 40 88 34 104 36C142 38 150 74 143 104C138 86 128 78 118 72C100 84 76 82 66 84C61 90 59 96 57 104Z"),
                     (.accent, "M128 60L118 36L138 46L156 32L152 58L136 66Z")]),
        Look(color: Color(0xB9D38A), skin: Color(0xF0C8A4), hair: Color(0xE9E4DC), clothes: Color(0x5C6B3C),
             back: [(.hair, "M56 92C38 86 42 118 58 124ZM144 92C162 86 158 118 142 124ZE100 42 13 13")],
             body: [(.accent, "M42 176L58 168L92 220L70 220ZM158 176L142 168L108 220L130 220Z")],
             front: [(.hair, "M62 118C70 128 86 120 100 122C114 120 130 128 138 118C144 158 118 196 100 204C82 196 56 158 62 118Z")]),
        Look(color: Color(0x8FD0F5), skin: Color(0xFBE0CC), hair: Color(0x33415F), clothes: Color(0xE8ECF2),
             back: [],
             body: [(.accent, "M92 160H108L114 206L100 218L86 206Z")],
             front: [(.hair, "M55 110C46 48 80 32 108 36C146 34 154 74 145 110C142 94 138 84 132 76C116 78 98 70 90 58C88 74 72 80 64 84C58 92 56 100 55 110Z"),
                     (.glasses, "R66 90 30 24 6R104 90 30 24 6M96 100H104")]),
        Look(color: Color(0xCBAEF5), skin: Color(0xFFE0CB), hair: Color(0x4A2F45), clothes: Color(0x8A5FB0),
             back: [(.hair, "M48 84C34 140 36 180 30 196C60 206 140 206 170 196C164 180 166 140 152 84Z")],
             body: [],
             front: [(.hair, "M55 108C48 44 84 38 100 38C116 38 152 44 145 108C140 92 136 84 134 80H66C64 84 60 92 55 108Z"),
                     (.accent, "M24 66C60 78 140 78 176 66C168 54 150 50 140 50C136 22 64 22 60 50C50 50 32 54 24 66Z")]),
        Look(color: Color(0xFFB14A), skin: Color(0xEEBB90), hair: Color(0x2F2430), clothes: Color(0xC8452F),
             back: [(.accent, "M142 74L186 62L174 80L190 94L142 86Z")],
             body: [(.accent, "M80 156L100 180L120 156L128 162L100 196L72 162Z")],
             front: [(.hair, "M54 92L38 66L58 64L50 36L76 46L86 16L104 40L130 18L130 46L158 40L144 64L164 72L146 92C140 80 130 76 100 76C70 76 60 80 54 92Z"),
                     (.accent, "M57 72C80 64 120 64 143 72L144 86C120 78 80 78 56 86Z")]),
        Look(color: Color(0x7FE0C3), skin: Color(0xF8D3B4), hair: Color(0x5A3A2C), clothes: Color(0x2F7F72),
             back: [(.clothes, "M34 172C24 60 66 22 100 14C134 22 176 60 166 172Z")],
             body: [(.accent, "E100 172 9 9M97 176H103L107 206L100 212L93 206Z")],
             front: [(.hair, "M58 92C58 60 80 48 100 48C120 48 142 60 142 92C128 84 122 74 114 66C98 82 76 82 58 92Z")]),
    ]
}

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
    let id: Int
    var mood: Mood?
    var isIllustrated = false

    var body: some View {
        let look = Look.of(id)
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
                        context.fill(path, with: .color(look.color))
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
