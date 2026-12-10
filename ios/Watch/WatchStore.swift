import Foundation
import Observation
import WatchConnectivity
import WidgetKit
import KeepInTouchCore

/// Everything the Watch app shows, and what it does when you tap. A tap changes the Watch's own
/// copy at once, so the screen never waits for the iPhone; the iPhone is told in the background.
@MainActor
@Observable
final class WatchStore {
    static let shared = WatchStore()

    private(set) var snapshot: WatchSnapshot? = WatchData.snapshot
    private(set) var pending: [WatchAction] = WatchData.pending
    /// Set again whenever the app comes forward, so the list turns over after midnight.
    var today = Day.today()

    /// What a tap changed, kept by the screen that offers Undo.
    struct Done: Equatable {
        let action: WatchAction
        let before: WatchPerson
        let after: WatchPerson
    }

    var day: WatchDay { WatchSync.day(base: snapshot, pending: pending, today: today) }

    private var people: [WatchPerson] {
        snapshot.map { WatchSync.people(base: $0, pending: pending) } ?? []
    }

    func person(_ id: String) -> WatchPerson? { people.first { $0.id == id } }

    func gotInTouch(_ person: WatchPerson) -> Done? {
        add(WatchAction(kind: .gotInTouch, person: person.id, day: today), changing: person)
    }

    func later(_ person: WatchPerson) -> Done? {
        add(WatchAction(kind: .later, person: person.id, day: today), changing: person)
    }

    func undo(_ done: Done) {
        add(.undo(done.action, before: done.before, day: today), changing: done.after)
    }

    @discardableResult
    private func add(_ action: WatchAction, changing before: WatchPerson) -> Done? {
        pending.append(action)
        save()
        PhoneLink.shared.send(action)
        guard let after = person(before.id) else { return nil }
        return Done(action: action, before: before, after: after)
    }

    /// A new copy from the iPhone. Anything it hasn't dealt with yet stays laid over it.
    func receive(_ new: WatchSnapshot) {
        if let old = snapshot, new.sent < old.sent { return }
        snapshot = new
        pending = WatchSync.stillPending(pending, after: new)
        save()
    }

    /// The actions the iPhone hasn't confirmed, for sending again.
    var unconfirmed: [WatchAction] { pending }

    private func save() {
        WatchData.snapshot = snapshot
        WatchData.pending = pending
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// The line to the iPhone. Copies of the list arrive here; taps leave from here. A tap goes
/// straight across when the iPhone is in reach and is queued by the system when it isn't, so
/// nothing done on the Watch is lost.
final class PhoneLink: NSObject, WCSessionDelegate {
    static let shared = PhoneLink()
    static let snapshotKey = "snapshot", actionKey = "action", helloKey = "hello"

    func start() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ action: WatchAction) {
        guard WCSession.isSupported(), let data = action.data else { return }
        let session = WCSession.default
        let message = [Self.actionKey: data]
        guard session.activationState == .activated else { return }  // sent again once the line is up
        if session.isReachable {
            session.sendMessage(message, replyHandler: { reply in
                Self.shared.take(reply)
            }, errorHandler: { _ in
                session.transferUserInfo(message)
            })
        } else {
            session.transferUserInfo(message)
        }
    }

    private func take(_ payload: [String: Any]) {
        guard let data = payload[Self.snapshotKey] as? Data, let snapshot = WatchSnapshot(data: data) else { return }
        Task { @MainActor in WatchStore.shared.receive(snapshot) }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        guard state == .activated else { return }
        take(session.receivedApplicationContext)
        let queued = Set(session.outstandingUserInfoTransfers.compactMap { transfer in
            (transfer.userInfo[Self.actionKey] as? Data).flatMap { WatchAction(data: $0) }?.id
        })
        Task { @MainActor in
            // Anything the iPhone never confirmed goes again; it ignores what it has already saved.
            for action in WatchStore.shared.unconfirmed where !queued.contains(action.id) { self.send(action) }
            if WatchStore.shared.snapshot == nil { self.askForList() }
        }
    }

    /// A Watch that has heard nothing yet asks for the list, when the iPhone is in reach.
    private func askForList() {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        session.sendMessage([Self.helloKey: true], replyHandler: { reply in Self.shared.take(reply) }, errorHandler: nil)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        take(applicationContext)
    }

    /// The iPhone uses this one when the list is on the watch face, so the face is brought up to date.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        take(userInfo)
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        guard session.isReachable else { return }
        Task { @MainActor in
            if WatchStore.shared.snapshot == nil { self.askForList() }
        }
    }
}
