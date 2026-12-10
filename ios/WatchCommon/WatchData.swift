import Foundation
import KeepInTouchCore

/// What the Watch keeps: the last copy the iPhone sent, and what was done on the Watch that the
/// iPhone hasn't confirmed yet. Both are in the place the Watch app shares with its watch-face
/// piece, so the face shows the same list as the app. The rules are in `WatchSync`.
enum WatchData {
    private static let snapshotKey = "watch.snapshot"
    private static let pendingKey = "watch.pending"

    static var snapshot: WatchSnapshot? {
        get { SharedPlace.defaults.data(forKey: snapshotKey).flatMap { WatchSnapshot(data: $0) } }
        set {
            if let data = newValue?.data { SharedPlace.defaults.set(data, forKey: snapshotKey) }
            else { SharedPlace.defaults.removeObject(forKey: snapshotKey) }
        }
    }

    static var pending: [WatchAction] {
        get {
            SharedPlace.defaults.data(forKey: pendingKey)
                .flatMap { try? JSONDecoder().decode([WatchAction].self, from: $0) } ?? []
        }
        set {
            if !newValue.isEmpty, let data = try? JSONEncoder().encode(newValue) { SharedPlace.defaults.set(data, forKey: pendingKey) }
            else { SharedPlace.defaults.removeObject(forKey: pendingKey) }
        }
    }

    /// What to show on `today`, from what is saved.
    static func day(_ today: Day) -> WatchDay {
        WatchSync.day(base: snapshot, pending: pending, today: today)
    }
}

extension WatchPerson {
    var initials: String { Wording.initials(for: name) }

    /// "5 months ago", or "Just added".
    func ago(today: Day) -> String { Wording.ago(since: lastDay, today: today) }

    func birthdayTag(today: Day) -> String? {
        birthdayIn(today: today).flatMap { Wording.birthday(in: $0, from: today) }
    }
}

extension WatchDay {
    /// The words for a day with no one to show.
    func words(today: Day) -> (title: String, detail: String?)? {
        switch state {
        case .list: nil
        case .waiting: (String(localized: "Open Been a While on your iPhone"), String(localized: "Your list will appear here."))
        case .setup: (String(localized: "Choose your people"), String(localized: "Open Been a While on your iPhone to start."))
        case .allDone(let n): (Wording.everyoneDone(), Wording.backInTouch(with: n))
        case .noOne(let next): (Wording.noOneToday(), next.map { Wording.nextList(on: $0, from: today) })
        }
    }
}

#if DEBUG
extension WatchData {
    /// For the simulator, which has no iPhone to hear from: the same three people as the boards.
    /// Launch with `-seedDemo`, `-seedDone` or `-seedEmpty`.
    static func seedIfAsked(today: Day = .today()) {
        let asked = ProcessInfo.processInfo.arguments
        func person(_ name: String, _ tier: Tier, ago: Int, interval: Int, birthdayIn: Int? = nil) -> WatchPerson {
            let last = today.adding(days: -ago)
            let birthday = birthdayIn.map { Calendar.current.dateComponents([.month, .day], from: today.adding(days: $0).date()) }
            return WatchPerson(id: WatchSync.shortID(name), name: name, tier: tier, next: last.adding(days: interval), last: last,
                               interval: interval, birthdayMonth: birthday?.month ?? 0, birthdayDay: birthday?.day ?? 0)
        }
        let three = [person("Aditi Rao", .b, ago: 160, interval: 60), person("Ben Carter", .b, ago: 65, interval: 60),
                     person("Dev Shah", .c, ago: 22, interval: 182, birthdayIn: 2)]
        if asked.contains("-seedDemo") {
            snapshot = WatchSnapshot(people: three, total: 3, perDay: 5)
            pending = []
        } else if asked.contains("-seedDone") {
            snapshot = WatchSnapshot(people: three, total: 3, perDay: 5)
            pending = three.map { WatchAction(kind: .gotInTouch, person: $0.id, day: today) }
        } else if asked.contains("-seedEmpty") {
            snapshot = WatchSnapshot(people: [], total: 0, perDay: 5)
            pending = []
        } else if asked.contains("-seedNothing") {
            snapshot = nil
            pending = []
        }
    }
}
#endif
