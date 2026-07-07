import SwiftData
import SwiftUI
import TipKit
import WidgetKit

@main
struct CatchUpApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var readingSession = ReadingSessionManager()

    init() {
        try? Tips.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(readingSession)
        }
        .modelContainer(SharedStore.container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
    }
}
