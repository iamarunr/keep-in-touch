import Foundation

/// How long ago something was, in the unit it reads best in. Always rounded down, so the app
/// never claims more time has passed than really has.
public enum Elapsed: Equatable, Sendable {
    case today, yesterday
    case days(Int), weeks(Int), months(Int), years(Int)

    /// `days` is whole days since the date; anything below 1 is today.
    public init(days n: Int) {
        if n <= 0 { self = .today }
        else if n == 1 { self = .yesterday }
        else if n < 14 { self = .days(n) }
        else if n < 84 { self = .weeks(n / 7) }
        else if n < 365 { self = .months(Int(Double(n) / 30.44)) }
        else { self = .years(n / 365) }
    }
}

/// The ring around a person. It is full right after you've been in touch and empties steadily
/// across the interval. Empty means it's time.
public enum Warmth {
    /// The share of the interval still left, from 1 (just in touch) down to 0 (time, or past it).
    /// `nil` when no date is known yet, which the app draws as a dashed ring.
    public static func fraction(lastContact: Day?, intervalDays: Int, today: Day) -> Double? {
        guard let lastContact else { return nil }
        let interval = Double(max(1, intervalDays))
        let gone = Double(max(0, lastContact.days(until: today)))
        return min(1, max(0, (interval - gone) / interval))
    }
}

public enum Birthday {
    /// Days from `today` to the next time this month and day comes round; 0 on the day itself.
    /// 29 February is kept on 28 February in years without one.
    public static func daysUntil(month: Int, day: Int, from today: Day) -> Int? {
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        let year = Int(today.iso.prefix(4)) ?? 1970
        func occurrence(_ y: Int) -> Day? {
            Day(String(format: "%04d-%02d-%02d", y, month, day))
                ?? (month == 2 && day == 29 ? Day(String(format: "%04d-02-28", y)) : nil)
        }
        guard let this = occurrence(year) else { return nil }
        if this >= today { return today.days(until: this) }
        return occurrence(year + 1).map { today.days(until: $0) }
    }
}

/// "Later" moves someone off today's list.
public enum Later {
    /// For this many days.
    public static let days = 7
}

/// Who is on today's list. The list is capped so a backlog never lands all at once: people you've
/// already been in touch with today, or moved to later today, use up places, and the rest wait.
public enum DailyList {
    /// A birthday this many days ahead, or nearer, puts someone on the list even if it isn't time yet.
    public static let birthdayWindow = 2
    /// Not for a birthday if you were in touch this recently, or chose Later this recently.
    public static let quietDays = 7

    public struct Entry<ID: Hashable & Sendable>: Sendable {
        public var id: ID
        public var tier: Tier
        public var name: String
        public var next: Day
        public var last: Day?
        public var laterOn: Day?
        public var birthdayIn: Int?

        public init(id: ID, tier: Tier, name: String, next: Day, last: Day?, laterOn: Day? = nil, birthdayIn: Int? = nil) {
            self.id = id; self.tier = tier; self.name = name; self.next = next
            self.last = last; self.laterOn = laterOn; self.birthdayIn = birthdayIn
        }
    }

    public struct Result<ID: Hashable & Sendable>: Sendable, Equatable {
        /// Today's list, in order.
        public var shown: [ID] = []
        /// It's time for these people too, but today's places are taken.
        public var waiting: [ID] = []
        /// People you were in touch with today.
        public var done: [ID] = []
    }

    public static func build<ID>(_ entries: [Entry<ID>], today: Day, perDay: Int) -> Result<ID> {
        var result = Result<ID>()
        result.done = entries.filter { $0.last == today }.sorted(by: order).map(\.id)
        let latered = entries.filter { $0.last != today && $0.laterOn == today && $0.next > today }.count

        let open = entries.filter { $0.last != today }
        let due = open.filter { $0.next <= today }.sorted(by: order)
        let quietFrom = today.adding(days: -quietDays)
        let birthdays = open.filter { e in
            guard e.next > today, let n = e.birthdayIn, (0...birthdayWindow).contains(n) else { return false }
            if let last = e.last, last > quietFrom { return false }
            if let later = e.laterOn, later > quietFrom { return false }
            return true
        }.sorted { ($0.birthdayIn ?? 0, $0.name) < ($1.birthdayIn ?? 0, $1.name) }

        // Birthdays can't wait, so they get their places first. They are listed after the others.
        let places = max(0, max(1, perDay) - result.done.count - latered)
        let withBirthday = Array(birthdays.prefix(places))
        let shownDue = Array(due.prefix(places - withBirthday.count))
        result.shown = (shownDue + withBirthday).map(\.id)
        result.waiting = due.dropFirst(shownDue.count).map(\.id)
        return result
    }

    /// Group first, then whoever has waited longest.
    private static func order<ID>(_ l: Entry<ID>, _ r: Entry<ID>) -> Bool {
        (l.tier.rawValue, l.next, l.name) < (r.tier.rawValue, r.next, r.name)
    }
}

extension Schedule {
    /// First reminders for a batch of new people with no date known: the first `today` of them
    /// are on today's list, and the rest arrive `perDay` at a time from tomorrow.
    public static func arrivals(count: Int, today: Day, startingToday: Int = 2, perDay: Int) -> [Day] {
        let per = max(1, perDay)
        return (0..<max(0, count)).map { i in
            i < startingToday ? today : today.adding(days: 1 + (i - startingToday) / per)
        }
    }
}

extension Cadences {
    /// Days between reminders for one person: their own pace when they have one, else their group's.
    public func days(for tier: Tier, ownPace: Int) -> Int {
        ownPace > 0 ? ownPace : days(for: tier)
    }
}

extension Schedule {
    /// After being in touch on `date` (today or earlier): one interval later, never before today.
    public static func afterContact(on date: Day, intervalDays: Int, today: Day) -> Day {
        max(today, date.adding(days: max(1, intervalDays)))
    }
}

/// "Remind me this evening", chosen on the daily reminder.
public enum Evening {
    /// Seven in the evening, in minutes after midnight.
    public static let usual = 19 * 60
    /// From this time on, the evening has started, so the reminder comes back an hour later instead.
    public static let startsAt = 18 * 60

    /// When to remind again, in minutes after midnight of the same day. `now` is in the same unit.
    /// Late at night the answer can pass 24 hours, which means after midnight.
    public static func minutes(now: Int) -> Int {
        now < startsAt ? usual : now + 60
    }
}

/// The private monthly summary: who you were in touch with.
public enum LookBack {
    public struct Summary: Equatable, Sendable {
        /// People you were in touch with during the month.
        public var people: Int
        /// Of those, people you hadn't been in touch with for `longGapDays` or more.
        public var afterLongGap: Int
    }

    /// `month` is "YYYY-MM". `contacts` is every logged contact, in any order.
    public static func summary<ID: Hashable>(contacts: [(person: ID, day: Day)], month: String, longGapDays: Int = 182) -> Summary {
        var byPerson: [ID: [Day]] = [:]
        for c in contacts { byPerson[c.person, default: []].append(c.day) }
        var people = 0, reunions = 0
        for days in byPerson.values {
            let sorted = days.sorted()
            guard sorted.contains(where: { $0.iso.hasPrefix(month) }) else { continue }
            people += 1
            let gap = zip(sorted, sorted.dropFirst()).contains { earlier, later in
                later.iso.hasPrefix(month) && earlier.days(until: later) >= longGapDays
            }
            if gap { reunions += 1 }
        }
        return Summary(people: people, afterLongGap: reunions)
    }
}
