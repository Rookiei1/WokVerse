import SwiftUI

@main
struct WokVerseApp: App {
    @StateObject private var engine = GameEngine()

    var body: some Scene {
        WindowGroup {
            GameRootView(engine: engine)
        }
    }
}
