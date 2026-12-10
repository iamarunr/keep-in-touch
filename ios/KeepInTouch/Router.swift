import Foundation
import Observation

/// Requests from outside the app's own screens to show something: a tap on the reminder,
/// on a widget, or "Open today's list" in Siri and Shortcuts.
@MainActor @Observable
final class Router {
    static let shared = Router()

    /// Goes up each time Today is asked for. `RootView` and `TodayView` watch it.
    private(set) var todayRequests = 0
    /// The person to show on top of Today, if the request named one. See `PersistentModel.key`.
    var personKey: String?

    func openToday() {
        personKey = nil
        todayRequests += 1
    }

    func open(_ url: URL) {
        guard url.scheme == AppLink.today.scheme else { return }
        personKey = AppLink.personKey(in: url)
        todayRequests += 1
    }
}
