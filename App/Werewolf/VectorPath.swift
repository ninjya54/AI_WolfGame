import SwiftUI

nonisolated extension Path {
    /// 絵のデータ（SVG の書き方のうち M L H V C Q Z だけ）から線を作る。
    /// 楕円は `E 中心x 中心y 半径x 半径y`、角丸の四角は `R x y 幅 高さ 角` と書く。
    /// `20E66` は指数の数として読まれるので、E の前には空白を置く
    init(vector text: String) {
        self.init()
        let scanner = Scanner(string: text)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: " ,\n")
        let commands = CharacterSet(charactersIn: "MLHVCQZER")
        var command: Character = "M"
        func number() -> CGFloat { CGFloat(scanner.scanDouble() ?? 0) }
        func point() -> CGPoint { CGPoint(x: number(), y: number()) }
        while !scanner.isAtEnd {
            let start = scanner.currentIndex
            if let letter = scanner.scanCharacters(from: commands)?.last { command = letter }
            let current = currentPoint ?? .zero
            switch command {
            case "M": move(to: point())
            case "L": addLine(to: point())
            case "H": addLine(to: CGPoint(x: number(), y: current.y))
            case "V": addLine(to: CGPoint(x: current.x, y: number()))
            case "C":
                let (first, second) = (point(), point())
                addCurve(to: point(), control1: first, control2: second)
            case "Q":
                let control = point()
                addQuadCurve(to: point(), control: control)
            case "E":
                let (center, radius) = (point(), point())
                addEllipse(in: CGRect(x: center.x - radius.x, y: center.y - radius.y, width: radius.x * 2, height: radius.y * 2))
            case "R":
                let rect = CGRect(origin: point(), size: CGSize(width: number(), height: number()))
                let radius = number()
                addRoundedRect(in: rect, cornerSize: CGSize(width: radius, height: radius))
            default: closeSubpath()
            }
            // 書き間違いで進めなくなったら、そこで終える
            guard scanner.currentIndex > start else { return }
        }
    }
}

nonisolated extension Color {
    init(_ hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

nonisolated enum Palette {
    static let background = Color(0x2A1730)
    static let deep = Color(0x1A0D20)
    static let ink = Color(0xFFF3E6)
    static let soft = Color(0xDCC3CF)
    static let button = Color(0x4A2C52)
    static let sky = LinearGradient(
        stops: [.init(color: Color(0x5B2A5E), location: 0), .init(color: Color(0xE06A5B), location: 0.62),
                .init(color: Color(0xFFB27A), location: 1)], startPoint: .top, endPoint: .bottom)
}
