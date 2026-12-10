import SwiftData
import SwiftUI
import KeepInTouchCore

/// Everyone you've chosen, with their rings, from the ones it's time for to the ones just in touch.
/// On iPad and Mac the sidebar can also ask for one group alone.
struct PeopleView: View {
    /// One group only; nil for everyone.
    var group: Tier?

    @Query(sort: \Person.name) private var everyone: [Person]
    @Environment(\.cadences) private var cadences
    @Environment(\.shownPerson) private var shown
    @State private var search = ""
    @State private var byGroup = false

    var body: some View {
        let today = Day.today()
        let people = group.map { g in everyone.filter { $0.tier == g } } ?? everyone
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        let rows = people.filter { q.isEmpty || $0.name.lowercased().contains(q) }
        NavigationStack {
            List {
                ColumnTitle(title: group?.label ?? String(localized: "People"),
                            subtitle: group.map { cadences.title(for: $0) } ?? Wording.people(people.count))
                if group == nil && !people.isEmpty && q.isEmpty {
                    Picker("Show", selection: $byGroup) {
                        Text("Everyone").tag(false)
                        Text("Groups").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: shown == nil ? 0 : Ember.margin, bottom: 0,
                                              trailing: shown == nil ? 0 : Ember.margin))
                    .listRowSeparator(.hidden)
                }
                if group == nil && byGroup && q.isEmpty {
                    ForEach(Tier.allCases) { tier in
                        let members = rows.filter { $0.tier == tier }
                        if !members.isEmpty {
                            Section {
                                ForEach(sorted(members, today: today)) { PersonLink(person: $0, today: today) }
                            } header: {
                                Text(verbatim: "\(tier.label) · \(cadences.title(for: tier))").sectionNote()
                            }
                        }
                    }
                } else {
                    Section { ForEach(sorted(rows, today: today)) { PersonLink(person: $0, today: today) } }
                }
            }
            .personList()
            .emberList()
            .compactSections()
            .overlay {
                if !q.isEmpty && rows.isEmpty {
                    ContentUnavailableView.search(text: search)
                } else if people.isEmpty, let group {
                    ContentUnavailableView("No one in \(group.label) yet", systemImage: "person.2",
                                           description: Text("Add someone, or change a person's group when you edit them."))
                }
            }
            .searchAlwaysInView(text: $search, prompt: Text("Search \(Wording.people(people.count))"))
            .navigationTitle(group?.label ?? String(localized: "People"))
            .toolbar { ToolbarItem(placement: .primaryAction) { AddButton() } }
            .toolbar(removing: shown == nil ? nil : .title)
            .navigationDestination(for: Person.self) { PersonView(person: $0) }
        }
    }

    /// Emptiest ring first: the people it's time for, down to those you were just in touch with.
    /// People with no date yet come last.
    private func sorted(_ list: [Person], today: Day) -> [Person] {
        list.sorted { a, b in
            let fa = a.warmth(today: today, cadences: cadences) ?? 2, fb = b.warmth(today: today, cadences: cadences) ?? 2
            return (fa, a.name) < (fb, b.name)
        }
    }
}

private struct PersonListStyle: ViewModifier {
    @Environment(\.shownPerson) private var shown

    func body(content: Content) -> some View {
        // Beside a person's screen the list is a plain column, and the row on show is marked.
        // The small title keeps the system from adding its big one above `ColumnTitle`.
        if shown == nil { content } else { content.listStyle(.plain).inlineTitle() }
    }
}

extension View {
    /// The look of a list of `PersonLink` rows in whichever layout the app is in.
    func personList() -> some View { modifier(PersonListStyle()) }
}
