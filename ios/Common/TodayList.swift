import Foundation
import SwiftData
import KeepInTouchCore

/// Today's list worked out from everyone's dates: who is shown, who is waiting, who is done.
struct TodayList {
    let today: Day
    var shown: [Person] = []
    var waiting: [Person] = []
    var done: [Person] = []

    init(people: [Person], today: Day, perDay: Int) {
        self.today = today
        let entries = people.map { p in
            DailyList.Entry(id: p.persistentModelID, tier: p.tier, name: p.name, next: p.nextDay, last: p.lastDay,
                            laterOn: p.laterOn.flatMap { Day($0) }, birthdayIn: p.birthdayIn(today: today))
        }
        let result = DailyList.build(entries, today: today, perDay: perDay)
        let byID = Dictionary(people.map { ($0.persistentModelID, $0) }, uniquingKeysWith: { a, _ in a })
        shown = result.shown.compactMap { byID[$0] }
        waiting = result.waiting.compactMap { byID[$0] }
        done = result.done.compactMap { byID[$0] }
    }
}

extension Array where Element == Person {
    /// The first day after `today` with anyone on the list, for "Next list on Friday".
    func nextListDay(after today: Day) -> Day? {
        compactMap { $0.nextContact > today.iso ? Day($0.nextContact) : nil }.min()
    }
}

/// Links into the app, from a widget or a reminder.
enum AppLink {
    static let today = URL(string: "beenawhile://today")!

    static func person(_ person: Person) -> URL {
        var parts = URLComponents()
        parts.scheme = "beenawhile"
        parts.host = "person"
        parts.queryItems = [URLQueryItem(name: "key", value: person.key)]
        return parts.url ?? today
    }

    /// The person a link points at, if it points at one.
    static func personKey(in url: URL) -> String? {
        guard url.scheme == "beenawhile", url.host == "person" else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "key" }?.value
    }
}

/// Marking someone as in touch today from outside the app's screens: a widget's circle, or Siri.
/// It is saved the same way as inside the app, with nothing written down about how.
@MainActor
enum QuickLog {
    /// What the last one changed, so it can be undone for a moment afterwards.
    struct Done: Codable {
        var person: String
        var checkIn: String
        var at: Date
        var previousLast: String?
        var previousNext: String
        var previousLaterOn: String?
    }

    /// How long a widget keeps the person in place with Undo.
    static let undoSeconds: TimeInterval = 60
    private static let key = "quickLog.lastDone"

    /// Set by the app, so reminders are rebuilt when this runs inside it.
    static var afterChange: (@MainActor () -> Void)?

    static var lastDone: Done? {
        get { SharedPlace.defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Done.self, from: $0) } }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) { SharedPlace.defaults.set(data, forKey: key) }
            else { SharedPlace.defaults.removeObject(forKey: key) }
        }
    }

    /// The last one, while Undo is still offered.
    static func undoable(at now: Date = Date()) -> Done? {
        guard let done = lastDone, now.timeIntervalSince(done.at) < undoSeconds, now >= done.at.addingTimeInterval(-5) else { return nil }
        return done
    }

    /// Returns the person, or nil when they're no longer in the app.
    @discardableResult
    static func gotInTouch(personKey: String) throws -> Person? {
        guard let context = Storage.shared?.mainContext, let person = context.person(key: personKey) else { return nil }
        let today = Day.today()
        guard person.lastDay != today else { return person }
        var done = Done(person: personKey, checkIn: "", at: Date(), previousLast: person.lastContact,
                        previousNext: person.nextContact, previousLaterOn: person.laterOn)
        let entry = person.logContact(on: today, channel: "Other", note: "", context: context, today: today)
        try context.save()
        done.checkIn = entry.key
        lastDone = done
        afterChange?()
        return person
    }

    static func undo() throws {
        guard let done = lastDone, let context = Storage.shared?.mainContext else { return }
        lastDone = nil
        guard let person = context.person(key: done.person) else { return }
        if let entry = context.checkIn(key: done.checkIn) { context.delete(entry) }
        person.lastContact = done.previousLast
        person.nextContact = done.previousNext
        person.laterOn = done.previousLaterOn
        try context.save()
        afterChange?()
    }
}
