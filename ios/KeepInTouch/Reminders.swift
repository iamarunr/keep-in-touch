import Foundation
import UserNotifications
import KeepInTouchCore

/// One local notification a day, at the time chosen in Settings, on days when someone is on the list.
/// Local notifications can't be computed at delivery time, so they're scheduled ahead for
/// `horizonDays` and rebuilt whenever the data changes or the app comes forward.
///
/// A long press on the reminder offers two choices: "Open today's list" and "Remind me this evening".
@MainActor
enum Reminders {
    static let horizonDays = 14

    private static let category = "today"
    private static let openAction = "open"
    private static let eveningAction = "evening"
    private static let duePrefix = "due-"
    private static let eveningPrefix = "evening-"
    private static let handler = Handler()

    /// Call once at launch, before the app finishes starting, so a tap on a reminder that opened
    /// the app still reaches it.
    static func start() {
        let center = UNUserNotificationCenter.current()
        center.delegate = handler
        let open = UNNotificationAction(identifier: openAction, title: String(localized: "Open today's list"),
                                        options: [.foreground])
        let evening = UNNotificationAction(identifier: eveningAction, title: String(localized: "Remind me this evening"))
        center.setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: [open, evening], intentIdentifiers: []),
        ])
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func refresh(people: [Person]) async {
        let center = UNUserNotificationCenter.current()
        let defaults = UserDefaults.standard
        let today = Day.today()
        let perDay = Keys.perDay(defaults)
        let hideNames = defaults.bool(forKey: Keys.hideNames)

        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(duePrefix) })
        let evening = pending.first { $0.identifier == eveningPrefix + today.iso }

        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        // The app never shows a count on its icon: no red badges.
        try? await center.setBadgeCount(0)

        func names(on day: Day) -> [String] {
            // Assumes nobody is contacted before then; the next refresh corrects it.
            let entries = people.map { p in
                DailyList.Entry(id: p.persistentModelID, tier: p.tier, name: p.name, next: p.nextDay, last: p.lastDay,
                                laterOn: p.laterOn.flatMap { Day($0) }, birthdayIn: p.birthdayIn(today: day))
            }
            let shown = DailyList.build(entries, today: day, perDay: perDay).shown
            let byID = Dictionary(entries.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
            return shown.compactMap { byID[$0] }
        }

        // "This evening" was chosen earlier today: keep it honest about who is still on the list.
        if let evening {
            let left = names(on: today)
            if left.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: [evening.identifier])
            } else {
                try? await center.add(UNNotificationRequest(identifier: evening.identifier,
                                                            content: content(names: left, hideNames: hideNames),
                                                            trigger: evening.trigger))
            }
        }

        guard defaults.bool(forKey: Keys.reminderOn) else { return }
        let minutes = defaults.object(forKey: Keys.reminderMinutes) as? Int ?? Keys.defaultReminderMinutes
        let calendar = Calendar.current
        for offset in 0..<horizonDays {
            let day = today.adding(days: offset)
            guard let fire = calendar.date(byAdding: .minute, value: minutes, to: day.date(calendar: calendar)),
                  fire > Date() else { continue }
            let list = names(on: day)
            guard !list.isEmpty else { continue }
            let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let request = UNNotificationRequest(identifier: duePrefix + day.iso, content: content(names: list, hideNames: hideNames),
                                                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))
            try? await center.add(request)
        }
        #if DEBUG
        let now = await center.pendingNotificationRequests()
        print("Reminders scheduled:", now.map { "\($0.identifier) \($0.content.title): \($0.content.body)" }.sorted())
        #endif
    }

    private static func content(names: [String], hideNames: Bool) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = names.count == 1 ? String(localized: "1 person today") : String(localized: "\(names.count) people today")
        content.body = hideNames ? String(localized: "Open Been a While to see your list.") : names.formatted(.list(type: .and))
        content.sound = .default
        content.categoryIdentifier = category
        return content
    }

    /// The same reminder again later today: at seven, or an hour from now once the evening has begun.
    private static func remindThisEvening(repeating original: UNNotificationContent) async {
        let calendar = Calendar.current
        let now = Date()
        let today = Day(now, calendar: calendar)
        let start = today.date(calendar: calendar)
        let minutesNow = Int(now.timeIntervalSince(start) / 60)
        guard let fire = calendar.date(byAdding: .minute, value: Evening.minutes(now: minutesNow), to: start),
              let content = original.mutableCopy() as? UNMutableNotificationContent else { return }
        let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let request = UNNotificationRequest(identifier: eveningPrefix + today.iso, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))
        try? await UNUserNotificationCenter.current().add(request)
        #if DEBUG
        print("Reminder moved to this evening:", when)
        #endif
    }

    /// Receives taps on the reminder and on its two choices.
    private final class Handler: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
            let content = response.notification.request.content
            switch response.actionIdentifier {
            case Reminders.eveningAction:
                await Reminders.remindThisEvening(repeating: content)
            case UNNotificationDefaultActionIdentifier, Reminders.openAction:
                await Router.shared.openToday()
            default:
                break
            }
        }

        /// With the app already open, the reminder still shows, quietly, as a banner.
        func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
            [.banner, .list]
        }
    }
}
