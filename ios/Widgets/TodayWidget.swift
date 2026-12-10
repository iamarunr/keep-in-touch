import AppIntents
import SwiftData
import SwiftUI
import WidgetKit
import KeepInTouchCore

@main
struct BeenAWhileWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
    }
}

/// Today's list on the Home Screen, the Lock Screen and in StandBy. It reads the same file as the
/// app and never changes it, except through the circle on the wide widget.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("The people on today's list.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}

struct TodayEntry: TimelineEntry {
    struct Row: Identifiable {
        /// The person's key; see `PersistentModel.key`.
        let id: String
        let name: String
        let initials: String
        let fraction: Double?
        /// "5 months ago".
        let ago: String
        let link: URL
        /// Marked a moment ago from this widget. Shown filled, with Undo.
        var done = false
    }

    enum State {
        /// No one has been added yet.
        case setup
        case list
        /// Everyone on today's list is done; the number of people.
        case allDone(Int)
        /// Nothing today; when the next list is, in words.
        case noOne(next: String?)
    }

    let date: Date
    var state: State
    /// The people still on today's list, in order.
    var rows: [Row] = []
    /// The person marked from the wide widget a moment ago, kept in place there with Undo.
    var justDone: Row?
    /// People still on today's list.
    var count = 0
    /// "Hide names in reminders" also covers the Lock Screen.
    var hideNames = false

    static let sample = TodayEntry(date: Date(), state: .list, rows: [
        Row(id: "a", name: "Aditi Rao", initials: "AR", fraction: 0, ago: Wording.ago(.months(5)), link: AppLink.today),
        Row(id: "b", name: "Ben Carter", initials: "BC", fraction: 0, ago: Wording.ago(.weeks(9)), link: AppLink.today),
    ], count: 3)
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        Task { @MainActor in
            let now = Self.entries(now: Date()).first
            // In the widget gallery, show what it looks like with people on it.
            if context.isPreview, now?.rows.isEmpty != false { completion(.sample) } else { completion(now ?? .sample) }
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        Task { @MainActor in
            completion(Timeline(entries: Self.entries(now: Date()), policy: .atEnd))
        }
    }

    /// Now, and the start of each of the next days, so the widget turns over at midnight by itself.
    @MainActor
    static func entries(now: Date) -> [TodayEntry] {
        guard let container = Storage.shared else { return [TodayEntry(date: now, state: .setup)] }
        let context = ModelContext(container)
        let people = (try? context.fetch(FetchDescriptor<Person>())) ?? []
        guard !people.isEmpty else { return [TodayEntry(date: now, state: .setup)] }

        let cadences = Keys.cadences(), perDay = Keys.perDay()
        let hideNames = Keys.current.bool(forKey: Keys.hideNames)
        let today = Day(now)
        var entries: [TodayEntry] = []

        for offset in 0..<3 {
            let day = today.adding(days: offset)
            let list = TodayList(people: people, today: day, perDay: perDay)
            func row(_ p: Person, done: Bool = false) -> TodayEntry.Row {
                .init(id: p.key, name: p.name, initials: p.initials, fraction: p.warmth(today: day, cadences: cadences),
                      ago: p.shortTime(today: day), link: AppLink.person(p), done: done)
            }
            let rows = list.shown.map { row($0) }
            let state: TodayEntry.State = !rows.isEmpty ? .list
                : !list.done.isEmpty ? .allDone(list.done.count)
                : .noOne(next: nextList(after: day, people: people))
            let entry = TodayEntry(date: offset == 0 ? now : day.date(), state: state, rows: rows,
                                   count: rows.count, hideNames: hideNames)

            // Just after a tap on the circle: the person stays in place for a moment, with Undo.
            if offset == 0, let last = QuickLog.undoable(at: now), let person = context.person(key: last.person),
               person.lastDay == today {
                var withUndo = entry
                withUndo.justDone = row(person, done: true)
                entries.append(withUndo)
                entries.append(TodayEntry(date: last.at.addingTimeInterval(QuickLog.undoSeconds), state: state,
                                          rows: rows, count: rows.count, hideNames: hideNames))
            } else {
                entries.append(entry)
            }
        }
        return entries
    }

    private static func nextList(after day: Day, people: [Person]) -> String? {
        people.nextListDay(after: day).map { Wording.nextList(on: $0, from: day) }
    }
}

// MARK: - Views

struct TodayWidgetView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode

    /// On a tinted or clear Home Screen, and on the Lock Screen, there is one colour only.
    private var one: Color? { mode == .fullColor ? nil : .primary }
    private var text: Color { one ?? Ember.text }
    private var muted: Color { one?.opacity(0.75) ?? Ember.muted }

    var body: some View {
        content
            .containerBackground(for: .widget) { Ember.card }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .systemMedium: medium
        case .accessoryInline: inline
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        default: small
        }
    }

    // MARK: Words for the states with no one to show

    private var words: (title: String, detail: String?)? {
        switch entry.state {
        case .list: nil
        case .setup: (String(localized: "Choose your people"), String(localized: "Open Been a While to start"))
        case .noOne(let next): (Wording.noOneToday(), next)
        case .allDone(let n): (Wording.everyoneDone(), Wording.backInTouch(with: n))
        }
    }

    private var countToday: String { Wording.peopleToday(entry.count) }

    private func wordsBlock(_ words: (title: String, detail: String?)) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            header(trailing: nil)
            Spacer(minLength: 0)
            Text(words.title).font(.headline).foregroundStyle(text)
            if let detail = words.detail {
                Text(detail).font(.footnote).foregroundStyle(muted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .widgetURL(AppLink.today)
    }

    private func header(trailing: String?) -> some View {
        HStack {
            Text("Today")
            Spacer()
            if let trailing { Text(trailing) }
        }
        .font(.footnote.weight(.semibold)).foregroundStyle(muted)
    }

    // MARK: Home Screen and StandBy

    @ViewBuilder
    private var small: some View {
        if let words {
            wordsBlock(words)
        } else if let row = entry.rows.first {
            VStack(spacing: 0) {
                WarmthRing(fraction: row.fraction, initials: row.initials, size: 72, oneColour: one)
                    .widgetAccentable()
                Text(row.name).font(.headline).foregroundStyle(text).lineLimit(1).minimumScaleFactor(0.75)
                    .padding(.top, 8)
                Text(row.ago).font(.footnote).foregroundStyle(muted).lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .combine)
            .widgetURL(row.link)
        }
    }

    @ViewBuilder
    private var medium: some View {
        let rows = Array(((entry.justDone.map { [$0] } ?? []) + entry.rows).prefix(2))
        if let words, rows.isEmpty {
            wordsBlock(words)
        } else {
            VStack(spacing: 0) {
                header(trailing: entry.count > 0 ? Wording.people(entry.count) : nil)
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { Divider().overlay(one?.opacity(0.2) ?? Ember.line) }
                    mediumRow(row).frame(maxHeight: .infinity)
                }
                if rows.count == 1 { Spacer().frame(maxHeight: .infinity) }
            }
            .widgetURL(AppLink.today)
        }
    }

    private func mediumRow(_ row: TodayEntry.Row) -> some View {
        HStack(spacing: 12) {
            Link(destination: row.link) {
                HStack(spacing: 12) {
                    WarmthRing(fraction: row.done ? 1 : row.fraction, initials: row.initials, size: 44, oneColour: one)
                        .widgetAccentable()
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.name).font(.callout.weight(.semibold)).foregroundStyle(text).lineLimit(1)
                        Text(row.done ? String(localized: "In touch today · Undo") : row.ago)
                            .font(.footnote).foregroundStyle(muted).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
            if row.done {
                Button(intent: UndoInTouchIntent()) {
                    Image(systemName: "checkmark").font(.footnote.weight(.bold))
                        .foregroundStyle(one == nil ? Ember.onButton : Color.black)
                        .frame(width: 44, height: 44)
                        .background(one ?? Ember.button, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Undo")
            } else {
                Button(intent: MarkInTouchIntent(personKey: row.id)) {
                    Circle().strokeBorder(one?.opacity(0.7) ?? Ember.edge, lineWidth: 2)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("I got in touch")
            }
        }
    }

    // MARK: Lock Screen

    @ViewBuilder
    private var inline: some View {
        if let words {
            Text(words.title)
        } else {
            Label(countToday, systemImage: "circle.dotted")
        }
    }

    @ViewBuilder
    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let row = entry.rows.first, words == nil {
                if entry.hideNames {
                    Text("\(entry.count)").font(.title2.weight(.semibold))
                } else {
                    WarmthRing(fraction: row.fraction, initials: row.initials, size: 54, oneColour: .primary)
                }
            } else if case .allDone = entry.state {
                Image(systemName: "checkmark").font(.title3.weight(.semibold))
            } else {
                Image(systemName: "circle.dotted").font(.title2)
            }
        }
        .widgetAccentable()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(words?.title ?? countToday)
        .widgetURL(AppLink.today)
    }

    @ViewBuilder
    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let words {
                Text(words.title).font(.headline).widgetAccentable()
                if let detail = words.detail { Text(detail).font(.footnote).opacity(0.86) }
            } else if entry.hideNames {
                Text(countToday).font(.headline).widgetAccentable()
                Text("Open Been a While to see your list.").font(.footnote).opacity(0.86)
            } else if let row = entry.rows.first {
                Text(row.name).font(.headline).lineLimit(1).widgetAccentable()
                Text(row.ago).font(.footnote).opacity(0.86).lineLimit(1)
                if let more = Wording.andMore(entry.count - 1) {
                    Text(more).font(.footnote).opacity(0.86).lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .widgetURL(AppLink.today)
    }
}

#Preview("Small", as: .systemSmall) { TodayWidget() } timeline: {
    TodayEntry.sample
    TodayEntry(date: Date(), state: .allDone(3))
}

#Preview("Medium", as: .systemMedium) { TodayWidget() } timeline: {
    TodayEntry.sample
}
