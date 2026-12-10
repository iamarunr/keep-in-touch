import SwiftData
import SwiftUI
import KeepInTouchCore

/// Where Today's rows lead.
enum TodayRoute: Hashable {
    /// People coming up within this many days.
    case upcoming(days: Int)
    /// People it's time for, beyond today's places.
    case waiting
}

struct TodayView: View {
    @Query private var people: [Person]
    @Query private var checkIns: [CheckIn]
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay
    @Environment(\.cadences) private var cadences
    @Environment(\.currentTab) private var currentTab
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var context
    @Environment(LaterCenter.self) private var laterCenter
    @Environment(\.shownPerson) private var shown
    @State private var path = NavigationPath()
    @State private var draft: ContactDraft?
    /// iPad and Mac only: the search field above the list finds anyone, not just today's people.
    @State private var search = ""

    var body: some View {
        let today = Day.today()
        let list = TodayList(people: people, today: today, perDay: perDay)
        let dayOne = isDayOne(today: today)
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        NavigationStack(path: $path) {
            List {
                ColumnTitle(title: String(localized: "Today"), subtitle: subtitle(list, dayOne: dayOne))
                if !q.isEmpty {
                    let found = people.filter { $0.name.lowercased().contains(q) }.sorted { $0.name < $1.name }
                    ForEach(found) { PersonLink(person: $0, today: today) }
                    if found.isEmpty {
                        ContentUnavailableView.search(text: search).cardRow()
                    }
                } else if !list.shown.isEmpty {
                    if dayOne {
                        Text("Start with someone today, if you like")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
                            .padding(.leading, 8)
                            .cardRow(top: 0, bottom: 2)
                    }
                    ForEach(list.shown) { person in card(person, today: today) }
                    if dayOne && people.count > list.shown.count { arriving }
                } else if !list.done.isEmpty {
                    FinishView(done: list.done, today: today).cardRow()
                } else {
                    nextList(today: today)
                }

                if q.isEmpty {
                    if !list.waiting.isEmpty { waitingRow(count: list.waiting.count) }
                    if !dayOne { comingUp(today: today, quiet: list.shown.isEmpty && list.done.isEmpty) }
                }
            }
            .listStyle(.plain)
            .emberList()
            .searchAndAdd(text: $search, shown: shown != nil, count: people.count)
            .animation(.default, value: list.shown.map(\.persistentModelID))
            .navigationTitle("Today")
            // On iPad and Mac the title and this line are at the head of the list instead.
            .navigationSubtitle(shown == nil ? subtitle(list, dayOne: dayOne) : "")
            .navigationDestination(for: Person.self) { PersonView(person: $0) }
            .navigationDestination(for: TodayRoute.self) { route in
                switch route {
                case .upcoming(let days): UpcomingList(days: days)
                case .waiting: WaitingList()
                }
            }
            .sheet(item: $draft) { GotInTouchSheet(draft: $0) }
        }
        // A reminder, a widget or Siri asked for Today, perhaps with one person on top. This sits on
        // the stack itself: the list underneath isn't updated while another screen covers it.
        .onChange(of: Router.shared.todayRequests, initial: true) {
            let key = Router.shared.personKey
            Router.shared.personKey = nil
            if let key, let person = context.person(key: key) {
                draft = nil
                if let shown {
                    path = NavigationPath()
                    shown.wrappedValue = person
                } else {
                    path = NavigationPath([person])
                }
            } else if Router.shared.todayRequests > 0 {
                draft = nil
                path = NavigationPath()
            }
        }
    }

    private func subtitle(_ list: TodayList, dayOne: Bool) -> String {
        if dayOne {
            return people.count == 1 ? String(localized: "You're set. 1 person added.")
                                     : String(localized: "You're set. \(people.count) people added.")
        }
        if !list.shown.isEmpty { return Wording.people(list.shown.count) }
        if !list.done.isEmpty { return "" }
        return String(localized: "No one today")
    }

    /// The first day: everyone was added today and nothing has been logged yet.
    private func isDayOne(today: Day) -> Bool {
        !people.isEmpty && checkIns.isEmpty && people.allSatisfy { $0.lastContact == nil && Day($0.createdAt) == today }
    }

    /// Pushed on iPhone; shown beside the list on iPad and Mac.
    private func open(_ person: Person) {
        if let shown { shown.wrappedValue = person } else { path.append(person) }
    }

    /// A person on today's list: a card on iPhone, a row beside their screen on iPad and Mac, where
    /// the ways to reach them are on that screen.
    @ViewBuilder
    private func entry(_ person: Person, today: Day) -> some View {
        if shown == nil {
            PersonCard(person: person, today: today) { reach in
                openURL(reach.url)
                draft = ContactDraft(person: person, channel: reach.channel, asking: true)
            }
            .contentShape(RoundedRectangle(cornerRadius: Ember.cardCorner))
            .onTapGesture { open(person) }
            .cardRow()
        } else {
            PersonLink(person: person) {
                HStack(spacing: 12) {
                    WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(person.name).font(.headline).foregroundStyle(Ember.text)
                        if let tag = person.birthdayTag(today: today) { Tag(text: tag) }
                        Text(person.timeLine(today: today)).font(.footnote).foregroundStyle(Ember.muted)
                    }
                }
                .padding(.vertical, 3)
            }
        }
    }

    private func card(_ person: Person, today: Day) -> some View {
        entry(person, today: today)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("Later", systemImage: "clock") { laterCenter.later(person) }.tint(Ember.edge)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button("I got in touch", systemImage: "checkmark") { draft = ContactDraft(person: person) }.tint(Ember.button)
        }
        .contextMenu {
            Button("I got in touch", systemImage: "checkmark") { draft = ContactDraft(person: person) }
            Button("Later", systemImage: "clock") { laterCenter.later(person) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(person.spokenSummary(today: today))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { open(person) }
        .accessibilityAction(named: "I got in touch") { draft = ContactDraft(person: person) }
        .accessibilityAction(named: "Later") { laterCenter.later(person) }
    }

    /// Day one only: says plainly that the rest of the batch is on its way.
    private var arriving: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("The rest arrive a few at a time").font(.headline).foregroundStyle(Ember.text)
            Text("Up to \(perDay) people a day, starting tomorrow. Nobody shows a time until you've been in touch once.")
                .font(.subheadline).foregroundStyle(Ember.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .overlay {
            RoundedRectangle(cornerRadius: Ember.cardCorner, style: .continuous)
                .strokeBorder(Ember.edge, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
        }
        .cardRow()
    }

    private func waitingRow(count: Int) -> some View {
        Button { path.append(TodayRoute.waiting) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(count == 1 ? "1 more person" : "\(count) more people").foregroundStyle(Ember.text)
                    Text("No rush. They come up over the next few days.").font(.footnote).foregroundStyle(Ember.muted)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Ember.edge)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card(padding: 16)
        .cardRow()
    }

    /// Nothing was due today, so say when the next list is.
    @ViewBuilder
    private func nextList(today: Day) -> some View {
        let upcoming = people.filter { $0.nextContact > today.iso }
        if let first = upcoming.map(\.nextContact).min(), let day = Day(first) {
            let count = upcoming.filter { $0.nextContact == first }.count
            let away = today.days(until: day)
            let weekday = day.date().formatted(.dateTime.weekday(.wide))
            VStack(alignment: .leading, spacing: 2) {
                Text(away == 1 ? "Your next list is tomorrow"
                     : away < 7 ? "Your next list is on \(weekday)"
                     : "Your next list is on \(Wording.date(day, today: today))")
                    .font(.headline).foregroundStyle(Ember.text)
                Text(Wording.people(count)).font(.subheadline).foregroundStyle(Ember.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 18)
            .cardRow()
        }
    }

    @ViewBuilder
    private func comingUp(today: Day, quiet: Bool) -> some View {
        let week = count(within: 7, of: today), month = count(within: 30, of: today)
        if month > 0 {
            Text("Coming up").font(.title3.bold()).foregroundStyle(Ember.text)
                .padding(.leading, 6).padding(.top, 12)
                .cardRow(top: 4, bottom: 4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                Button { path.append(TodayRoute.upcoming(days: 7)) } label: {
                    ValueRow(label: String(localized: "This week"), value: Wording.people(week))
                }
                .padding(.vertical, 10)
                Divider().overlay(Ember.line)
                Button { path.append(TodayRoute.upcoming(days: 30)) } label: {
                    ValueRow(label: String(localized: "Next 30 days"), value: Wording.people(month))
                }
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .rowsCard()
            .cardRow()
        }
        if quiet {
            Button { currentTab.wrappedValue = .people } label: {
                ValueRow(label: String(localized: "Choose someone yourself"), value: String(localized: "People"))
            }
            .buttonStyle(.plain)
            .card(padding: 14)
            .cardRow()
        }
    }

    private func count(within days: Int, of today: Day) -> Int {
        let end = today.adding(days: days).iso
        return people.filter { $0.nextContact > today.iso && $0.nextContact <= end }.count
    }
}

/// iPad and Mac: search for anyone and add people from above the list, whichever list is showing.
private struct SearchAndAdd: ViewModifier {
    @Binding var text: String
    let wide: Bool
    let count: Int

    func body(content: Content) -> some View {
        if wide {
            content
                .searchAlwaysInView(text: $text, prompt: Text("Search \(Wording.people(count))"))
                .toolbar { ToolbarItem(placement: .primaryAction) { AddButton() } }
                // `ColumnTitle` is the title here; this keeps the system's own out of the way.
                .toolbar(removing: .title)
                .inlineTitle()
        } else {
            content
        }
    }
}

private extension View {
    func searchAndAdd(text: Binding<String>, shown: Bool, count: Int) -> some View {
        modifier(SearchAndAdd(text: text, wide: shown, count: count))
    }
}

/// The quiet finish: the rings you refilled today.
struct FinishView: View {
    let done: [Person]
    let today: Day
    @Environment(\.cadences) private var cadences
    @Environment(\.shownPerson) private var shown

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                // The list column on iPad and Mac is narrower than a phone.
                ForEach(done.prefix(shown == nil ? 4 : 3)) { person in
                    VStack(spacing: 6) {
                        WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials, size: 72)
                        Text(person.firstName).font(.footnote).foregroundStyle(Ember.muted).lineLimit(1)
                    }
                    .frame(maxWidth: 84)
                }
            }
            .accessibilityHidden(true)
            Text("That's everyone for today")
                .font(.title2.bold()).foregroundStyle(Ember.text).multilineTextAlignment(.center)
                .padding(.top, 28)
            Text(done.count == 1 ? "Back in touch with 1 person" : "Back in touch with \(done.count) people")
                .font(.body).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 90).padding(.bottom, 40)
        .accessibilityElement(children: .combine)
    }
}

/// People coming up in the next days, grouped by day.
struct UpcomingList: View {
    let days: Int
    @Query(sort: \Person.nextContact) private var people: [Person]

    var body: some View {
        let today = Day.today()
        let end = today.adding(days: days).iso
        let upcoming = people.filter { $0.nextContact > today.iso && $0.nextContact <= end }
        let byDay = Dictionary(grouping: upcoming, by: \.nextContact).sorted { $0.key < $1.key }
        List {
            ForEach(byDay, id: \.key) { iso, group in
                Section(header(iso)) {
                    ForEach(group.sorted { $0.name < $1.name }) { PersonLink(person: $0, today: today) }
                }
            }
        }
        .personList()
        .emberList()
        .overlay {
            if upcoming.isEmpty {
                ContentUnavailableView("No one in this time", systemImage: "calendar")
            }
        }
        .navigationTitle(days <= 7 ? "This week" : "Next \(days) days")
        .inlineTitle()
    }

    private func header(_ iso: String) -> String {
        guard let day = Day(iso) else { return iso }
        return day.date().formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}

/// People it's time for, beyond today's places.
struct WaitingList: View {
    @Query private var people: [Person]
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay

    var body: some View {
        let today = Day.today()
        let waiting = TodayList(people: people, today: today, perDay: perDay).waiting
        List(waiting) { PersonLink(person: $0, today: today) }
        .personList()
        .emberList()
        .navigationTitle(Wording.people(waiting.count))
        .inlineTitle()
    }
}
