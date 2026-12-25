import SwiftUI

@main
struct WerewolfApp: App {
    @State private var model = ModelStore()
    @State private var session: GameSession?

    var body: some Scene {
        WindowGroup {
            Group {
                if let session {
                    GameView(session: session) {
                        session.quit()
                        self.session = nil
                    }
                } else {
                    TitleView(model: model) { name in session = GameSession(playerName: name, model: model) }
                }
            }
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.background.ignoresSafeArea())
            .foregroundStyle(Palette.ink)
            .fontDesign(.rounded)
            .preferredColorScheme(.dark)
            .tint(Palette.ink)
            .task { await model.prepare() }
            #if MEASURE
            .task { await Measure.run(model: model) { session = $0 } }
            #endif
        }
    }
}
