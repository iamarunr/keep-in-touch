import SwiftUI
import KeepInTouchCore

/// Been a While on the Watch: today's list at a glance, and two buttons for each person.
/// It keeps no data of its own; see `WatchStore` and, for the rules, `WatchSync` in the package.
@main
struct BeenAWhileWatchApp: App {
    @Environment(\.scenePhase) private var phase

    init() {
        #if DEBUG
        WatchData.seedIfAsked()
        #endif
        PhoneLink.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            TodayScreen()
                .environment(WatchStore.shared)
                .tint(Ember.accent)
        }
        .onChange(of: phase) {
            if phase == .active { WatchStore.shared.today = .today() }
        }
    }
}
