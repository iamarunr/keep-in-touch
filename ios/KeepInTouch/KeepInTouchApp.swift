import SwiftData
import SwiftUI
import WidgetKit
import KeepInTouchCore

@main
struct KeepInTouchApp: App {
    private let container: ModelContainer
    @State private var laterCenter = LaterCenter()

    init() {
        container = Storage.app
        SyncMonitor.shared.start()
        // Here, not in a view: a tap on a reminder can start the app without showing a window.
        Reminders.start()
        QuickLog.afterChange = {
            WatchLink.shared.push()
            Task { await Reminders.refresh(people: (try? Storage.app.mainContext.fetch(FetchDescriptor<Person>())) ?? []) }
        }
        // Also here, not in a view: a tap on the Watch can start the app in the background.
        WatchLink.shared.start()
    }

    var body: some Scene {
        #if os(macOS)
        Window("Been a While", id: "main") {
            RootView()
                .formStyle(.grouped)
                .environment(laterCenter)
                .task { SettingsSync.start() }
        }
        .defaultSize(width: 1040, height: 700)
        .modelContainer(container)

        // Settings has its own window on Mac, opened from the sidebar, the app menu or the menu bar.
        Settings {
            SettingsView()
                .formStyle(.grouped)
                .frame(minWidth: 480, idealWidth: 520, minHeight: 520, idealHeight: 620)
                .tint(Ember.accent)
        }
        .modelContainer(container)

        MenuBarExtra {
            MenuBarView().modelContainer(container).environment(laterCenter)
        } label: {
            MenuBarLabel().modelContainer(container)
        }
        .menuBarExtraStyle(.window)
        #else
        WindowGroup {
            RootView()
                .environment(laterCenter)
                .task { SettingsSync.start() }
        }
        .modelContainer(container)
        #endif
    }
}

enum AppTab: Hashable { case today, people, settings }

struct RootView: View {
    @State private var tab = AppTab.today
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(LaterCenter.self) private var laterCenter
    @Query private var people: [Person]
    @AppStorage(Keys.reminderOn) private var reminderOn = false
    @AppStorage(Keys.reminderMinutes) private var reminderMinutes = Keys.defaultReminderMinutes
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay
    @AppStorage(Keys.hideNames) private var hideNames = false
    @AppStorage(Keys.cadA) private var cadA = Cadences.standard.a
    @AppStorage(Keys.cadB) private var cadB = Cadences.standard.b
    @AppStorage(Keys.cadC) private var cadC = Cadences.standard.c
    @AppStorage(Keys.cadD) private var cadD = Cadences.standard.d

    var body: some View {
        Group {
            if people.isEmpty {
                WelcomeView()
            } else if sizeClass == .regular {
                // iPad at full width, and Mac: sidebar, list and person side by side.
                WideView()
                    .safeAreaInset(edge: .bottom) { laterBar(aboveTabBar: false) }
            } else {
                TabView(selection: $tab) {
                    Tab("Today", systemImage: "sun.max", value: AppTab.today) { TodayView() }
                    Tab("People", systemImage: "person.2", value: AppTab.people) { PeopleView() }
                    Tab("Settings", systemImage: "slider.horizontal.3", value: AppTab.settings) { SettingsView() }
                }
                .environment(\.currentTab, $tab)
                .safeAreaInset(edge: .bottom) { laterBar(aboveTabBar: true) }
            }
        }
        .tint(Ember.accent)
        .environment(\.cadences, Cadences(a: cadA, b: cadB, c: cadC, d: cadD))
        .onOpenURL { Router.shared.open($0) }
        .onChange(of: Router.shared.todayRequests) { tab = .today }
        .task(id: refreshKey) {
            #if DEBUG
            DemoData.seedIfAsked(context: context, existing: people)
            #endif
            // The widgets read the saved file and a copy of these settings, so both go first.
            try? context.save()
            Keys.copyToWidgets()
            WidgetCenter.shared.reloadAllTimelines()
            WatchLink.shared.push()
            await Reminders.refresh(people: people)
        }
    }

    /// Undo for the last "Later". It leaves by itself after a few seconds.
    @ViewBuilder
    private func laterBar(aboveTabBar: Bool) -> some View {
        if let undo = laterCenter.undo {
            LaterBar(undo: undo, today: .today()) { withAnimation { laterCenter.undoLast() } }
                .frame(maxWidth: 460)
                .padding(.bottom, aboveTabBar ? 56 : 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: undo.id) {
                    try? await Task.sleep(for: .seconds(6))
                    if laterCenter.undo?.id == undo.id { withAnimation { laterCenter.undo = nil } }
                }
        }
    }

    // Reminders and widgets are rebuilt whenever anything they depend on changes, and each time the
    // app comes forward or leaves.
    private var refreshKey: [String] {
        people.map { $0.name + $0.tierRaw + $0.nextContact + ($0.lastContact ?? "") + ($0.laterOn ?? "") + "\($0.ownPace)" }.sorted()
            + ["\(reminderOn)", "\(reminderMinutes)", "\(perDay)", "\(hideNames)", "\(scenePhase == .active)",
               "\(cadA) \(cadB) \(cadC) \(cadD)"]
    }
}
