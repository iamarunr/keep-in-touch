import Foundation
import KeepInTouchCore

/// Names of the values kept in UserDefaults. Views read and write them with @AppStorage.
enum Keys {
    static let cadA = "cadence.A", cadB = "cadence.B", cadC = "cadence.C", cadD = "cadence.D"
    static let goal = "weeklyGoal"
    static let reminderOn = "reminder.on"
    static let reminderMinutes = "reminder.minutes"   // minutes after midnight
    static let countryCode = "whatsapp.countryCode"
    static let iCloudSync = "icloud.sync"             // read once at launch; see Storage

    static let perDay = "today.perDay"                // the most people on today's list
    static let hideNames = "reminder.hideNames"

    static let defaultReminderMinutes = 9 * 60
    static let defaultGoal = 3
    static let defaultPerDay = 5

    /// Where settings are read from: the app's own in the app, the shared copy inside the widgets.
    static var current: UserDefaults { SharedPlace.inWidgets ? SharedPlace.defaults : .standard }

    /// The settings the widgets need. The app copies them across whenever they change.
    private static let forWidgets = [cadA, cadB, cadC, cadD, perDay, hideNames]

    static func copyToWidgets() {
        let shared = SharedPlace.defaults
        guard shared !== UserDefaults.standard else { return }
        for key in forWidgets {
            if let value = UserDefaults.standard.object(forKey: key) { shared.set(value, forKey: key) }
            else { shared.removeObject(forKey: key) }
        }
    }

    static func perDay(_ defaults: UserDefaults = current) -> Int {
        max(1, defaults.object(forKey: perDay) as? Int ?? defaultPerDay)
    }

    static func cadences(_ defaults: UserDefaults = current) -> Cadences {
        func n(_ key: String, _ fallback: Int) -> Int { defaults.object(forKey: key) as? Int ?? fallback }
        let s = Cadences.standard
        return Cadences(a: n(cadA, s.a), b: n(cadB, s.b), c: n(cadC, s.c), d: n(cadD, s.d))
    }

    static func set(_ c: Cadences, _ defaults: UserDefaults = .standard) {
        defaults.set(c.a, forKey: cadA); defaults.set(c.b, forKey: cadB)
        defaults.set(c.c, forKey: cadC); defaults.set(c.d, forKey: cadD)
    }
}
