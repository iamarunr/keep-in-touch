import AppIntents
import SwiftData
import WidgetKit
import KeepInTouchCore

// What Siri, Shortcuts and Spotlight can do with the app. The spoken phrases never contain a
// person's name, so no names are handed to Siri ahead of time; a person is picked from a list.

/// A person, as Shortcuts and Siri see them.
struct PersonEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Person"
    static let defaultQuery = PersonQuery()

    let id: String
    let name: String
    let detail: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(detail)")
    }

    @MainActor
    init(_ person: Person, today: Day) {
        id = person.key
        name = person.name
        detail = person.timeLine(today: today)
    }
}

struct PersonQuery: EntityStringQuery {
    @MainActor
    private func everyone() -> [Person] {
        (try? Storage.app.mainContext.fetch(FetchDescriptor<Person>(sortBy: [SortDescriptor(\.name)]))) ?? []
    }

    @MainActor
    func entities(for identifiers: [String]) async throws -> [PersonEntity] {
        let today = Day.today()
        let context = Storage.app.mainContext
        return identifiers.compactMap { context.person(key: $0) }.map { PersonEntity($0, today: today) }
    }

    @MainActor
    func entities(matching string: String) async throws -> [PersonEntity] {
        let today = Day.today()
        return everyone().filter { $0.name.localizedCaseInsensitiveContains(string) }.map { PersonEntity($0, today: today) }
    }

    /// Today's list first, then everyone else by name.
    @MainActor
    func suggestedEntities() async throws -> [PersonEntity] {
        let today = Day.today()
        let people = everyone()
        let shown = TodayList(people: people, today: today, perDay: Keys.perDay()).shown
        let first = Set(shown.map(\.persistentModelID))
        return (shown + people.filter { !first.contains($0.persistentModelID) }).map { PersonEntity($0, today: today) }
    }
}

/// "Who's on my Been a While list?"
struct TodayListIntent: AppIntent {
    static let title: LocalizedStringResource = "Who's on today's list"
    static let description = IntentDescription("Tells you who to get in touch with today.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<[PersonEntity]> {
        let today = Day.today()
        let people = (try? Storage.app.mainContext.fetch(FetchDescriptor<Person>())) ?? []
        let list = TodayList(people: people, today: today, perDay: Keys.perDay())
        let entities = list.shown.map { PersonEntity($0, today: today) }
        let names = list.shown.map(\.name).formatted(.list(type: .and))
        let dialog: IntentDialog = switch list.shown.count {
        case 0: list.done.isEmpty ? "No one today." : "That's everyone for today."
        case 1: "1 person today: \(names)."
        default: "\(list.shown.count) people today: \(names)."
        }
        return .result(value: entities, dialog: dialog)
    }
}

/// "I got in touch", for one person. Saved as in touch today.
struct GotInTouchIntent: AppIntent {
    static let title: LocalizedStringResource = "I got in touch"
    static let description = IntentDescription("Saves that you were in touch with someone today, and sets their next reminder.")

    @Parameter(title: "Person", requestValueDialog: "Who did you get in touch with?")
    var person: PersonEntity

    static var parameterSummary: some ParameterSummary {
        Summary("I got in touch with \(\.$person)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let saved = try QuickLog.gotInTouch(personKey: person.id) else {
            return .result(dialog: "That person is no longer in Been a While.")
        }
        WidgetCenter.shared.reloadAllTimelines()
        let wait = Cadences.about(days: saved.interval())
        return .result(dialog: "Saved. The next reminder is in \(wait).")
    }
}

/// Opens the app on Today.
struct OpenTodayIntent: AppIntent {
    static let title: LocalizedStringResource = "Open today's list"
    static let description = IntentDescription("Opens Been a While on today's list.")
    static let supportedModes: IntentModes = .foreground

    @MainActor
    func perform() async throws -> some IntentResult {
        Router.shared.openToday()
        return .result()
    }
}

struct BeenAWhileShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TodayListIntent(),
                    phrases: ["Who's on my \(.applicationName) list",
                              "Who should I get in touch with in \(.applicationName)"],
                    shortTitle: "Today's list", systemImageName: "sun.max")
        AppShortcut(intent: GotInTouchIntent(),
                    phrases: ["I got in touch in \(.applicationName)",
                              "Save a contact in \(.applicationName)"],
                    shortTitle: "I got in touch", systemImageName: "checkmark.circle")
        AppShortcut(intent: OpenTodayIntent(),
                    phrases: ["Open today's list in \(.applicationName)"],
                    shortTitle: "Open today's list", systemImageName: "list.bullet")
    }
}
