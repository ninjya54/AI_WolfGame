import SwiftUI
import WerewolfCore

struct TitleView: View {
    let model: ModelStore
    let start: (String) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    /// 開くたびに違う顔ぶれを見せる
    @State private var cast = CastMember.all.shuffled().prefix(5).enumerated().map { Player(id: $0.offset, name: "", member: $0.element) }
    @AppStorage("playerName") private var name = "ハル"

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ZStack(alignment: .bottom) {
                    Backdrop()
                    HStack(spacing: -34) { ForEach(cast) { FigureView(player: $0) } }
                        .padding(.horizontal, 4)
                }
                // これより高いと、名前の欄がキーボードに隠れる
                .frame(height: 215)
                .clipShape(.rect(cornerRadius: 28))
                VStack(spacing: 8) {
                    Text("AI人狼").font(.largeTitle.weight(.black))
                    Text("あなたと4人のAIで話し合い、人狼を見つけるゲームです。AIはこの端末の中だけで動きます。")
                        .foregroundStyle(Palette.soft).multilineTextAlignment(.center)
                }
                status
            }
            .padding(20)
        }
        // ふだんは 1 画面に収まるので動かさない。文字をとても大きくしているときだけ送れる
        .scrollDisabled(!typeSize.isAccessibilitySize)
        // AI がないと遊べないので、取り消しは置かず OK だけにする
        .alert("AIモデルのダウンロードが必要です", isPresented: .constant(isMissing)) {
            Button("OK") { model.startDownload() }
        } message: {
            Text((downloadError.map { $0 + "\n\n" } ?? "") + """
                このゲームでは、登場人物の会話をAIが作ります。AIは端末の中で動くため、遊ぶにはAIモデルのダウンロードが必須です。

                約\(ModelStore.downloadSize)をダウンロードします。Wi-Fiでの接続をおすすめします。ダウンロードは最初の1回だけです。
                """)
        }
    }

    private var isMissing: Bool { if case .missing = model.state { true } else { false } }
    private var downloadError: String? { if case .missing(let error) = model.state { error } else { nil } }

    @ViewBuilder private var status: some View {
        switch model.state {
        case .checking, .loading:
            ProgressView("AIを準備しています")
        case .unsupported:
            Text("この端末ではAIを動かせません。メモリが8GB以上のiPhone・iPadが必要です。").multilineTextAlignment(.center)
        case .missing:
            // 案内（downloadNotice）が前に出ている
            EmptyView()
        case .downloading(let fraction):
            ProgressView(value: min(1, max(0, fraction))) { Text("AIモデルをダウンロード中 \(Int(fraction * 100))%") }
            Text("終わるまで、この画面を開いたままにしてください。").font(.footnote).foregroundStyle(Palette.soft)
        case .failed(let message):
            Text(message)
            Button("もう一度") { Task { await model.retryLoading() } }.buttonStyle(MainButton())
        case .ready:
            VStack(alignment: .leading, spacing: 6) {
                Text("あなたの名前（\(GameSession.nameLimit)文字まで）").font(.subheadline).foregroundStyle(Palette.soft)
                TextField("名前", text: $name).textFieldStyle(PlainField()).accessibilityIdentifier("name")
                if GameSession.validName(name) == nil {
                    Text("名前を入れてください。").font(.footnote).foregroundStyle(Color(0xFFB27A))
                }
            }
            Button("ゲームを始める") { start(name) }.buttonStyle(MainButton())
                .disabled(GameSession.validName(name) == nil).accessibilityIdentifier("start")
        }
    }
}

struct PlainField: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration.padding(12).background(Palette.deep, in: .rect(cornerRadius: 14))
    }
}

struct MainButton: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity, minHeight: 48)
            .background(Palette.ink, in: .capsule).foregroundStyle(Palette.deep)
            .opacity(!isEnabled ? 0.4 : configuration.isPressed ? 0.7 : 1)
    }
}

struct SubButton: ButtonStyle {
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.bold)).padding(.horizontal, 14).frame(minHeight: 44)
            .background(isSelected ? Palette.ink : Palette.button, in: .capsule)
            .foregroundStyle(isSelected ? Palette.deep : Palette.ink)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
