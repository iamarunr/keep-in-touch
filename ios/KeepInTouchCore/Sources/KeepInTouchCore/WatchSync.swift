import Foundation

// How the iPhone and the Watch stay in step.
//
// The Watch keeps no database. The iPhone sends it a small copy of the people who could be on
// the list in the next two weeks (a `WatchSnapshot`), and the Watch works out each day's list
// itself with the same rule as the iPhone, so it is right at midnight with the phone in a drawer.
//
// What you do on the Watch is applied to its copy at once and sent to the iPhone as a
// `WatchAction`. The iPhone saves it, then sends a new copy that names the actions it has dealt
// with. Until then the Watch keeps them and lays them over whatever copy it holds.

/// One person as the Watch knows them: enough to work out the list and draw a row.
public struct WatchPerson: Codable, Sendable, Hashable, Identifiable {
    /// A short name for the person that only the iPhone can turn back into them.
    public var id: String
    public var name: String
    public var tier: Tier
    public var next: String
    public var last: String?
    public var laterOn: String?
    /// Days between reminders, with the person's own pace already taken into account.
    public var interval: Int
    /// 0 when the birthday isn't known.
    public var birthdayMonth: Int
    public var birthdayDay: Int

    public init(id: String, name: String, tier: Tier, next: Day, last: Day? = nil, laterOn: Day? = nil,
                interval: Int, birthdayMonth: Int = 0, birthdayDay: Int = 0) {
        self.id = id; self.name = name; self.tier = tier; self.next = next.iso
        self.last = last?.iso; self.laterOn = laterOn?.iso; self.interval = interval
        self.birthdayMonth = birthdayMonth; self.birthdayDay = birthdayDay
    }

    // Short names: this travels to the Watch for every person, every time something changes.
    enum CodingKeys: String, CodingKey {
        case id = "i", name = "n", tier = "t", next = "x", last = "l", laterOn = "o"
        case interval = "v", birthdayMonth = "m", birthdayDay = "d"
    }

    public var nextDay: Day? { Day(next) }
    public var lastDay: Day? { last.flatMap { Day($0) } }
    public var laterDay: Day? { laterOn.flatMap { Day($0) } }

    public func birthdayIn(today: Day) -> Int? {
        Birthday.daysUntil(month: birthdayMonth, day: birthdayDay, from: today)
    }

    public func warmth(today: Day) -> Double? {
        Warmth.fraction(lastContact: lastDay, intervalDays: interval, today: today)
    }

    /// How long since you were last in touch; nil when no date is known.
    public func elapsed(today: Day) -> Elapsed? {
        lastDay.map { Elapsed(days: $0.days(until: today)) }
    }
}

/// What the iPhone sends.
public struct WatchSnapshot: Codable, Sendable, Equatable {
    public var people: [WatchPerson]
    /// Everyone in the app, also those not sent. Zero means no one has been added yet.
    public var total: Int
    public var perDay: Int
    /// "Hide names in reminders" also covers the watch face.
    public var hideNames: Bool
    /// The actions from the Watch the iPhone has dealt with, newest last.
    public var applied: [String]
    public var sent: Date

    public init(people: [WatchPerson], total: Int, perDay: Int, hideNames: Bool = false,
                applied: [String] = [], sent: Date = Date()) {
        self.people = people; self.total = total; self.perDay = perDay
        self.hideNames = hideNames; self.applied = applied; self.sent = sent
    }

    public var data: Data? { try? JSONEncoder().encode(self) }

    public init?(data: Data) {
        guard let decoded = try? JSONDecoder().decode(WatchSnapshot.self, from: data) else { return nil }
        self = decoded
    }

    /// Whether the Watch would show the same thing; when it was sent doesn't count.
    public func sameContent(as other: WatchSnapshot) -> Bool {
        people == other.people && total == other.total && perDay == other.perDay
            && hideNames == other.hideNames && applied == other.applied
    }
}

/// Something done on the Watch, on its way to the iPhone.
public struct WatchAction: Codable, Sendable, Equatable, Identifiable {
    public enum Kind: String, Codable, Sendable { case gotInTouch, later, undo }

    public var id: String
    public var kind: Kind
    /// The person's `WatchPerson.id`.
    public var person: String
    /// The Watch's own day when it happened.
    public var day: String
    /// For Undo: the action being undone, and the person as they were before it.
    public var target: String?
    public var before: WatchPerson?

    public init(id: String = UUID().uuidString, kind: Kind, person: String, day: Day,
                target: String? = nil, before: WatchPerson? = nil) {
        self.id = id; self.kind = kind; self.person = person; self.day = day.iso
        self.target = target; self.before = before
    }

    public var data: Data? { try? JSONEncoder().encode(self) }

    public init?(data: Data) {
        guard let decoded = try? JSONDecoder().decode(WatchAction.self, from: data) else { return nil }
        self = decoded
    }

    /// Undoes `action`, which changed `before`.
    public static func undo(_ action: WatchAction, before: WatchPerson, day: Day) -> WatchAction {
        WatchAction(kind: .undo, person: action.person, day: day, target: action.id, before: before)
    }
}

/// What the Watch shows today.
public struct WatchDay: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        /// Nothing has arrived from the iPhone yet.
        case waiting
        /// No one has been added in the iPhone app.
        case setup
        case list
        /// Everyone on today's list is done; the number of people.
        case allDone(Int)
        /// Nothing today; the day of the next list, when there is one.
        case noOne(next: Day?)
    }

    public var state: State
    /// The people still on today's list, in order.
    public var shown: [WatchPerson]
    public var hideNames: Bool

    public init(state: State, shown: [WatchPerson] = [], hideNames: Bool = false) {
        self.state = state; self.shown = shown; self.hideNames = hideNames
    }
}

public enum WatchSync {
    /// How far ahead the Watch can work out its own list without hearing from the iPhone.
    public static let horizonDays = 14
    /// The most people sent. A few hundred fit easily; this keeps the message small.
    public static let maxPeople = 200
    /// How many dealt-with actions the iPhone names in each copy.
    public static let appliedKept = 60

    /// A short, stable name for a person's long key. The same key gives the same name on any
    /// device and after any restart.
    public static func shortID(_ key: String) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in key.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return String(hash, radix: 36)
    }

    /// The people worth sending: everyone today's list needs, then whoever is due soonest.
    public static func forWatch(_ people: [WatchPerson], today: Day, perDay: Int) -> [WatchPerson] {
        let byID = Dictionary(people.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let list = list(people, today: today, perDay: perDay)
        var chosen: [WatchPerson] = (list.shown + list.done).compactMap { byID[$0] }
        chosen += people.filter { $0.laterDay == today && $0.lastDay != today }
        var taken = Set(chosen.map(\.id))

        let until = today.adding(days: horizonDays)
        let soon = people.filter { person in
            guard !taken.contains(person.id) else { return false }
            if let next = person.nextDay, next <= until { return true }
            if let n = person.birthdayIn(today: today), n <= horizonDays + DailyList.birthdayWindow { return true }
            return false
        }.sorted { ($0.next, $0.tier.rawValue, $0.name) < ($1.next, $1.tier.rawValue, $1.name) }

        for person in soon where chosen.count < maxPeople {
            chosen.append(person)
            taken.insert(person.id)
        }
        return chosen
    }

    /// The same rule as the iPhone's Today.
    public static func list(_ people: [WatchPerson], today: Day, perDay: Int) -> DailyList.Result<String> {
        let entries = people.compactMap { p -> DailyList.Entry<String>? in
            guard let next = p.nextDay else { return nil }
            return DailyList.Entry(id: p.id, tier: p.tier, name: p.name, next: next, last: p.lastDay,
                                   laterOn: p.laterDay, birthdayIn: p.birthdayIn(today: today))
        }
        return DailyList.build(entries, today: today, perDay: perDay)
    }

    /// What one action does to the Watch's copy. Doing the same action twice changes nothing more.
    public static func apply(_ action: WatchAction, to people: inout [WatchPerson]) {
        let index = people.firstIndex { $0.id == action.person }
        guard let day = Day(action.day) else { return }
        switch action.kind {
        case .gotInTouch:
            guard let index else { return }
            let latest = max(day, people[index].lastDay ?? day)
            people[index].last = latest.iso
            people[index].next = Schedule.afterContact(on: latest, intervalDays: people[index].interval, today: day).iso
            people[index].laterOn = nil
        case .later:
            guard let index else { return }
            people[index].next = day.adding(days: Later.days).iso
            people[index].laterOn = day.iso
        case .undo:
            guard let before = action.before else { return }
            if let index { people[index] = before } else { people.append(before) }
        }
    }

    /// The iPhone's copy with everything it hasn't dealt with yet laid over it.
    public static func people(base: WatchSnapshot, pending: [WatchAction]) -> [WatchPerson] {
        var people = base.people
        for action in stillPending(pending, after: base) { apply(action, to: &people) }
        return people
    }

    /// The actions the iPhone hasn't named as dealt with.
    public static func stillPending(_ pending: [WatchAction], after snapshot: WatchSnapshot) -> [WatchAction] {
        let applied = Set(snapshot.applied)
        return pending.filter { !applied.contains($0.id) }
    }

    /// Adds a dealt-with action to the list the iPhone sends, forgetting the oldest.
    public static func remembering(_ id: String, in applied: [String]) -> [String] {
        Array((applied.filter { $0 != id } + [id]).suffix(appliedKept))
    }

    public static func day(base: WatchSnapshot?, pending: [WatchAction], today: Day) -> WatchDay {
        guard let base else { return WatchDay(state: .waiting) }
        guard base.total > 0 else { return WatchDay(state: .setup, hideNames: base.hideNames) }
        let people = people(base: base, pending: pending)
        let byID = Dictionary(people.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let list = list(people, today: today, perDay: base.perDay)
        let shown = list.shown.compactMap { byID[$0] }
        if !shown.isEmpty { return WatchDay(state: .list, shown: shown, hideNames: base.hideNames) }
        if !list.done.isEmpty { return WatchDay(state: .allDone(list.done.count), hideNames: base.hideNames) }
        let next = people.compactMap(\.nextDay).filter { $0 > today }.min()
        return WatchDay(state: .noOne(next: next), hideNames: base.hideNames)
    }
}
