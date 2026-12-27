import SwiftUI

@main
struct FernwordApp: App {
    @State private var game = Game()

    var body: some Scene {
        WindowGroup {
            GameView(game: game)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
        }
    }
}

extension Color {
    static let fern = Color(red: 0.13, green: 0.36, blue: 0.25)
    static let cream = Color(red: 0.99, green: 0.97, blue: 0.90)
    static let honey = Color(red: 0.98, green: 0.77, blue: 0.33)
}
