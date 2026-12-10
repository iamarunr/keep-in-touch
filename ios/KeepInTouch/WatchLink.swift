import Foundation
import SwiftData
import WidgetKit
import KeepInTouchCore
#if os(iOS)
import WatchConnectivity
#endif

/// The iPhone's side of the line to the Watch. It sends the Watch a small copy of the people who
/// could be on the list soon, and saves what is done on the Watch as if it had been done here.
/// The Watch never holds the database; the rules for both sides are `WatchSync` in the package.
/// On iPad and Mac there is no Watch, and none of this does anything.
final class WatchLink: NSObject {
    static let shared = WatchLink()

    static let snapshotKey = "snapshot", actionKey = "action", helloKey = "hello"
    private static let appliedKey = "watch.applied"
    private static let recordsKey = "watch.records"
    /// How many actions from the Watch can still be undone exactly.
    private static let recordsKept = 20

    #if os(iOS)
    /// The last copy sent, so the Watch isn't told the same thing twice.
    @MainActor private var lastSent: WatchSnapshot?
    #endif

    /// Called once at launch, also when the system starts the app in the background for the Watch.
    func start() {
        #if os(iOS)
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        #endif
    }

    /// Sends the Watch a new copy if what it would show has changed.
    @MainActor
    func push(always: Bool = false) {
        #if os(iOS)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        let snapshot = Self.snapshot()
        if !always, let lastSent, lastSent.sameContent(as: snapshot) { return }
        guard let data = snapshot.data else { return }
        let message = [Self.snapshotKey: data]
        do {
            try session.updateApplicationContext(message)
            lastSent = snapshot
        } catch {
            print("Couldn't send the list to the Watch: \(error)")
        }
        // With the list on the watch face, this one wakes the Watch to redraw it. The system
        // allows a limited number a day; past that, the face catches up when the Watch next looks.
        if session.isComplicationEnabled, session.remainingComplicationUserInfoTransfers > 0 {
            session.transferCurrentComplicationUserInfo(message)
        }
        #endif
    }
}

#if os(iOS)
extension WatchLink {
    private static var applied: [String] {
        get { UserDefaults.standard.stringArray(forKey: appliedKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: appliedKey) }
    }

    /// What each recent action from the Watch changed, so its Undo can put it back exactly.
    private static var records: [String: QuickLog.Done] {
        get {
            UserDefaults.standard.data(forKey: recordsKey)
                .flatMap { try? JSONDecoder().decode([String: QuickLog.Done].self, from: $0) } ?? [:]
        }
        set {
            let newest = newValue.sorted { $0.value.at > $1.value.at }.prefix(recordsKept)
            let kept = Dictionary(uniqueKeysWithValues: newest.map { ($0.key, $0.value) })
            if let data = try? JSONEncoder().encode(kept) { UserDefaults.standard.set(data, forKey: recordsKey) }
        }
    }

    @MainActor
    private static func everyone() -> [Person] {
        (try? Storage.app.mainContext.fetch(FetchDescriptor<Person>())) ?? []
    }

    /// The short name the Watch knows a person by. It is worked out from the person's place in
    /// the database, written the same way every time, so it is the same after the app restarts.
    /// (`Person.key` can't be used: its parts come out in a different order from one time to the next.)
    static func watchID(_ person: Person) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = (try? encoder.encode(person.persistentModelID)) ?? Data(person.key.utf8)
        return WatchSync.shortID(String(decoding: data, as: UTF8.self))
    }

    /// The copy for the Watch, from what is saved now.
    @MainActor
    static func snapshot(today: Day = .today()) -> WatchSnapshot {
        let people = everyone()
        let cadences = Keys.cadences(.standard), perDay = Keys.perDay(.standard)
        let all = people.map { p in
            WatchPerson(id: watchID(p), name: p.name, tier: p.tier, next: p.nextDay, last: p.lastDay,
                        laterOn: p.laterOn.flatMap { Day($0) }, interval: p.interval(cadences),
                        birthdayMonth: p.birthdayMonth, birthdayDay: p.birthdayDay)
        }
        return WatchSnapshot(people: WatchSync.forWatch(all, today: today, perDay: perDay), total: people.count,
                             perDay: perDay, hideNames: UserDefaults.standard.bool(forKey: Keys.hideNames), applied: applied)
    }

    /// Saves one thing done on the Watch. An action that arrives twice is saved once.
    @MainActor
    static func handle(_ action: WatchAction) {
        guard !applied.contains(action.id) else { return }
        // Named as dealt with whatever happens next, so the Watch stops holding on to it.
        applied = WatchSync.remembering(action.id, in: applied)

        let context = Storage.app.mainContext
        guard let day = Day(action.day),
              let person = everyone().first(where: { watchID($0) == action.person }) else {
            print("Watch: no one here matches \(action.person) for \(action.kind.rawValue)")
            return
        }
        let today = Day.today()

        switch action.kind {
        case .gotInTouch:
            // Already saved for that day or a later one, here or on another device.
            if let last = person.lastDay, last >= day { return }
            var record = QuickLog.Done(person: person.key, checkIn: "", at: Date(), previousLast: person.lastContact,
                                       previousNext: person.nextContact, previousLaterOn: person.laterOn)
            let entry = person.logContact(on: min(day, today), channel: "Other", note: "", context: context, today: today)
            try? context.save()
            record.checkIn = entry.key
            records[action.id] = record

        case .later:
            if let last = person.lastDay, last >= day { return }
            records[action.id] = QuickLog.Done(person: person.key, checkIn: "", at: Date(), previousLast: person.lastContact,
                                               previousNext: person.nextContact, previousLaterOn: person.laterOn)
            person.later(today: day)

        case .undo:
            if let target = action.target, let record = records[target] {
                if !record.checkIn.isEmpty, let entry = context.checkIn(key: record.checkIn) { context.delete(entry) }
                person.lastContact = record.previousLast
                person.nextContact = record.previousNext
                person.laterOn = record.previousLaterOn
                records[target] = nil
            } else if let before = action.before {
                // Too long ago to know exactly what was added; the dates go back as the Watch had them.
                person.lastContact = before.last
                person.nextContact = before.next
                person.laterOn = before.laterOn
            }
        }
        try? context.save()
        QuickLog.afterChange?()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func action(in payload: [String: Any]) -> WatchAction? {
        (payload[actionKey] as? Data).flatMap { WatchAction(data: $0) }
    }
}

extension WatchLink: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.push() }
    }

    // A second Watch, or a switch between Watches: start again with the new one.
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }

    /// The Watch app was installed, or the list was put on the watch face.
    func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.push(always: true) }
    }

    /// A tap on the Watch while the iPhone is in reach. The answer is the new copy.
    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        let action = Self.action(in: message)
        Task { @MainActor in
            if let action { Self.handle(action) }
            replyHandler(Self.snapshot().data.map { [Self.snapshotKey: $0] } ?? [:])
            // The same copy also goes the slow way, in case the answer doesn't arrive.
            self.push()
        }
    }

    /// A tap on the Watch that waited for the iPhone.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let action = Self.action(in: userInfo) else { return }
        Task { @MainActor in
            Self.handle(action)
            // Always, so the Watch hears it was dealt with even when nothing else changed.
            self.push(always: true)
        }
    }
}
#endif
