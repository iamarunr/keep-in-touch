import Foundation
import SwiftData
import KeepInTouchCore

// Both models follow CloudKit's rules (every property has a default, relationships are optional,
// no unique constraints), so iCloud sync can be turned on later without migrating data.
// Dates are "YYYY-MM-DD" strings, as in the web app. See `Day`.

@Model
final class Person {
    var name: String = ""
    var tierRaw: String = Tier.c.rawValue
    var email: String = ""
    var phone: String = ""
    var city: String = ""
    var tags: [String] = []
    var notes: String = ""
    var lastContact: String?
    var nextContact: String = ""
    var metOn: String?
    var createdAt: Date = Date()
    /// The phone contact this person was picked from. It can differ between devices.
    var contactIdentifier: String?
    /// Days between reminders for this person alone; 0 means the same as their group.
    var ownPace: Int = 0
    /// 0 when the birthday isn't known. The year isn't kept.
    var birthdayMonth: Int = 0
    var birthdayDay: Int = 0
    var howMet: String = ""
    /// The day "Later" was last chosen, so today's list knows a place was used.
    var laterOn: String?
    @Relationship(deleteRule: .cascade, inverse: \CheckIn.person) var checkIns: [CheckIn]? = []

    init(name: String, tier: Tier, email: String = "", phone: String = "", city: String = "",
         tags: [String] = [], notes: String = "", lastContact: Day? = nil, nextContact: Day,
         metOn: Day? = nil, contactIdentifier: String? = nil,
         birthdayMonth: Int = 0, birthdayDay: Int = 0, howMet: String = "") {
        self.birthdayMonth = birthdayMonth
        self.birthdayDay = birthdayDay
        self.howMet = howMet
        self.name = name
        self.tierRaw = tier.rawValue
        self.email = email
        self.phone = phone
        self.city = city
        self.tags = tags
        self.notes = notes
        self.lastContact = lastContact?.iso
        self.nextContact = nextContact.iso
        self.metOn = metOn?.iso
        self.contactIdentifier = contactIdentifier
    }

    var tier: Tier {
        get { Tier(rawValue: tierRaw) ?? .c }
        set { tierRaw = newValue.rawValue }
    }
    var nextDay: Day { Day(nextContact) ?? .today() }
    var lastDay: Day? { lastContact.flatMap { Day($0) } }

    /// Newest first.
    var history: [CheckIn] {
        (checkIns ?? []).sorted { ($0.date, $0.createdAt) > ($1.date, $1.createdAt) }
    }
}

@Model
final class CheckIn {
    var date: String = ""
    var channel: String = ""
    var note: String = ""
    var createdAt: Date = Date()
    var person: Person?

    init(date: Day, channel: String, note: String = "") {
        self.date = date.iso
        self.channel = channel
        self.note = note
    }
}

enum Channel {
    static let all = ["Message", "WhatsApp", "Call", "Email", "In person", "Other"]
}

/// What "Later" changed, so Undo can put it back.
struct LaterUndo: Identifiable {
    let id = UUID()
    let person: Person
    let previousNext: String
    let previousLaterOn: String?
    let returns: Day
}

extension Person {
    /// How long "Later" moves someone on.
    static let laterDays = Later.days

    /// Days between reminders: this person's own pace if they have one, else their group's.
    func interval(_ cadences: Cadences = Keys.cadences()) -> Int {
        cadences.days(for: tier, ownPace: ownPace)
    }

    /// Records being in touch on `date` (today or earlier) and sets the next reminder from it.
    @discardableResult
    func logContact(on date: Day, channel: String, note: String, context: ModelContext, today: Day = .today()) -> CheckIn {
        let entry = CheckIn(date: date, channel: channel, note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        context.insert(entry)
        entry.person = self
        let latest = max(date, lastDay ?? date)
        lastContact = latest.iso
        nextContact = Schedule.afterContact(on: latest, intervalDays: interval(), today: today).iso
        laterOn = nil
        return entry
    }

    /// Moves this person off today's list for a week. Returns what's needed to undo it.
    @discardableResult
    func later(today: Day = .today()) -> LaterUndo {
        let returns = today.adding(days: Person.laterDays)
        let undo = LaterUndo(person: self, previousNext: nextContact, previousLaterOn: laterOn, returns: returns)
        nextContact = returns.iso
        laterOn = today.iso
        return undo
    }

    func undoLater(_ undo: LaterUndo) {
        nextContact = undo.previousNext
        laterOn = undo.previousLaterOn
    }

    /// After the group or pace changes: one interval after the last contact, never before today.
    /// Someone with no date yet keeps the day they were due to arrive.
    private func reschedule(today: Day) {
        guard let last = lastDay else { return }
        nextContact = Schedule.afterContact(on: last, intervalDays: interval(), today: today).iso
    }

    func changeGroup(to group: Tier, today: Day = .today()) {
        tier = group
        reschedule(today: today)
    }

    func changeOwnPace(to days: Int, today: Day = .today()) {
        ownPace = max(0, days)
        reschedule(today: today)
    }

    /// The most recent note you wrote after being in touch, with its day.
    var lastNote: (text: String, day: Day)? {
        for entry in history where !entry.note.isEmpty {
            if let day = Day(entry.date) { return (entry.note, day) }
        }
        return nil
    }

    func birthdayIn(today: Day) -> Int? {
        Birthday.daysUntil(month: birthdayMonth, day: birthdayDay, from: today)
    }

    func warmth(today: Day, cadences: Cadences) -> Double? {
        Warmth.fraction(lastContact: lastDay, intervalDays: interval(cadences), today: today)
    }
}

extension Array where Element == Person {
    /// The order of the Today list: tier first, then whoever has waited longest.
    func byTierThenDue() -> [Person] {
        sorted { ($0.tierRaw, $0.nextContact, $0.name) < ($1.tierRaw, $1.nextContact, $1.name) }
    }

    /// Matches the web app's import rule: email first, then exact name.
    func firstMatching(email: String, name: String, contactIdentifier: String? = nil) -> Person? {
        let e = email.lowercased()
        if let id = contactIdentifier, let hit = first(where: { $0.contactIdentifier == id }) { return hit }
        if !e.isEmpty, let hit = first(where: { $0.email.lowercased() == e }) { return hit }
        return first { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }
}

// How a person is put into words. The words themselves are in `Wording`.
extension Person {
    var initials: String { Wording.initials(for: name) }

    /// "Last in touch 5 months ago", or "Just added" when no date is known.
    func timeLine(today: Day) -> String {
        guard let last = lastDay else { return Wording.justAdded() }
        return Wording.lastInTouch(Elapsed(days: last.days(until: today)))
    }

    /// "5 months ago", or "Just added".
    func shortTime(today: Day) -> String { Wording.ago(since: lastDay, today: today) }

    /// "Close friends · Every 2 months".
    func paceLine(_ cadences: Cadences) -> String {
        "\(tier.label) · \(Cadences.every(days: interval(cadences)))"
    }

    func birthdayTag(today: Day) -> String? {
        birthdayIn(today: today).flatMap { Wording.birthday(in: $0, from: today) }
    }
}
