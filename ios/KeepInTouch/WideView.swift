import SwiftData
import SwiftUI
import KeepInTouchCore

/// What the sidebar can show in the list beside it.
enum SidebarItem: Hashable {
    case today, people
    case group(Tier)
}

/// The layout for iPad and Mac: a sidebar, the list it chose, and one person beside the list.
/// The lists are the same screens as on iPhone; they find out which layout they're in from
/// `shownPerson`, and show a person here instead of pushing their screen.
struct WideView: View {
    @Query private var people: [Person]
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay
    @State private var item: SidebarItem? = .today
    @State private var person: Person?
    @State private var showingSettings = false

    var body: some View {
        let list = TodayList(people: people, today: .today(), perDay: perDay)
        NavigationSplitView {
            List(selection: $item) {
                Text("Today").badge(list.shown.count).tag(SidebarItem.today)
                Text("People").badge(people.count).tag(SidebarItem.people)
                Section("Groups") {
                    ForEach(Tier.allCases) { tier in
                        Text(tier.label)
                            .badge(people.filter { $0.tier == tier }.count)
                            .tag(SidebarItem.group(tier))
                    }
                }
            }
            .navigationTitle("Been a While")
            .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 300)
            .safeAreaInset(edge: .bottom) {
                OpenSettingsButton { showingSettings = true }
                    .buttonStyle(.plain)
                    .foregroundStyle(Ember.text)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 20).padding(.bottom, 6)
            }
        } content: {
            Group {
                switch item ?? .today {
                case .today: TodayView()
                case .people: PeopleView()
                case .group(let tier): PeopleView(group: tier).id(tier)
                }
            }
            .navigationSplitViewColumnWidth(min: 300, ideal: 350, max: 440)
        } detail: {
            NavigationStack {
                if let person, person.modelContext != nil, !person.isDeleted {
                    PersonView(person: person).id(person.persistentModelID)
                } else {
                    NoOneShown()
                }
            }
        }
        .environment(\.shownPerson, $person)
        .environment(\.currentTab, sidebarAsTab)
        .sheet(isPresented: $showingSettings) { SettingsView { showingSettings = false } }
        // On Today, start with the first person on show, as the phone starts with the first card,
        // and move on to the next when one is done with (Later, or removed).
        .onChange(of: item, initial: true) { showFirstOfToday() }
        .onChange(of: person == nil) { showFirstOfToday() }
        .onChange(of: Router.shared.todayRequests) { item = .today }
        // Someone removed here or on another device can't stay on show.
        .onChange(of: people.map(\.persistentModelID)) {
            if let shown = person, !people.contains(where: { $0 === shown }) { person = nil }
        }
    }

    private func showFirstOfToday() {
        guard item == .today, person == nil else { return }
        // Someone just removed can still be in `people` for a moment; never put them on show.
        let here = people.filter { !$0.isDeleted && $0.modelContext != nil }
        person = TodayList(people: here, today: .today(), perDay: perDay).shown.first
    }

    /// Lets a screen written for the tab bar ("Choose someone yourself") move the sidebar instead.
    private var sidebarAsTab: Binding<AppTab> {
        Binding {
            item == .today ? .today : .people
        } set: { tab in
            switch tab {
            case .today: item = .today
            case .people: item = .people
            case .settings: showingSettings = true
            }
        }
    }
}

/// The space beside the list when nobody is on show.
private struct NoOneShown: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "person.2").font(.system(size: 40, weight: .light)).foregroundStyle(Ember.edge)
                .padding(.bottom, 6)
                .accessibilityHidden(true)
            Text("Choose someone from the list")
                .font(.title3.weight(.semibold)).foregroundStyle(Ember.text)
            Text("Their ring, the ways to reach them and your last note appear here.")
                .font(.subheadline).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Ember.page)
    }
}
