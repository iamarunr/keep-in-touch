import AppIntents
import WidgetKit

// What the circles on a widget do. On iOS 27 and later these run inside the app, which also
// rebuilds the reminders and syncs. On iOS 26 they run inside the widget, which saves to the same
// file; the app catches up the next time it opens.

/// The empty circle beside a person on a widget.
struct MarkInTouchIntent: AppIntent {
    static let title: LocalizedStringResource = "I got in touch"
    static let isDiscoverable = false

    @available(iOS 27.0, macOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Person") var personKey: String

    init() {}
    init(personKey: String) { self.personKey = personKey }

    @MainActor
    func perform() async throws -> some IntentResult {
        try QuickLog.gotInTouch(personKey: personKey)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// The filled circle, for a moment after it was tapped.
struct UndoInTouchIntent: AppIntent {
    static let title: LocalizedStringResource = "Undo"
    static let isDiscoverable = false

    @available(iOS 27.0, macOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @MainActor
    func perform() async throws -> some IntentResult {
        try QuickLog.undo()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
