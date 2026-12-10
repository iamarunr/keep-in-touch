import SwiftUI
import WidgetKit
import KeepInTouchCore

@main
struct BeenAWhileWatchFace: WidgetBundle {
    var body: some Widget {
        FaceWidget()
    }
}

/// Today's list on the watch face and in the Smart Stack: a round slot, a wide one, a corner,
/// or one line of text. It reads what the Watch app last saved and changes nothing; a tap opens
/// the app.
struct FaceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: FaceProvider()) { entry in
            FaceView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("The people on today's list.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryCorner, .accessoryInline])
    }
}

struct FaceEntry: TimelineEntry {
    let date: Date
    let today: Day
    var day: WatchDay

    static var sample: FaceEntry {
        let today = Day.today()
        let last = today.adding(days: -160)
        let aditi = WatchPerson(id: "a", name: "Aditi Rao", tier: .b, next: last.adding(days: 60), last: last, interval: 60)
        let ben = WatchPerson(id: "b", name: "Ben Carter", tier: .b, next: today, last: today.adding(days: -63), interval: 60)
        let dev = WatchPerson(id: "c", name: "Dev Shah", tier: .c, next: today, last: today.adding(days: -22), interval: 182)
        return FaceEntry(date: Date(), today: today, day: WatchDay(state: .list, shown: [aditi, ben, dev]))
    }
}

struct FaceProvider: TimelineProvider {
    func placeholder(in context: Context) -> FaceEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (FaceEntry) -> Void) {
        let now = Self.entries(now: Date())[0]
        // In the gallery of complications, show what it looks like with people on it.
        completion(context.isPreview && now.day.shown.isEmpty ? .sample : now)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FaceEntry>) -> Void) {
        completion(Timeline(entries: Self.entries(now: Date()), policy: .atEnd))
    }

    /// Now, and the start of each of the next days, so the face turns over at midnight by itself.
    static func entries(now: Date) -> [FaceEntry] {
        let today = Day(now)
        return (0..<3).map { offset in
            let day = today.adding(days: offset)
            return FaceEntry(date: offset == 0 ? now : day.date(), today: day, day: WatchData.day(day))
        }
    }
}

struct FaceView: View {
    let entry: FaceEntry
    @Environment(\.widgetFamily) private var family

    private var first: WatchPerson? { entry.day.shown.first }
    private var count: Int { entry.day.shown.count }
    private var words: (title: String, detail: String?)? { entry.day.words(today: entry.today) }
    private var hideNames: Bool { entry.day.hideNames }
    private var isDone: Bool { if case .allDone = entry.day.state { true } else { false } }

    /// What VoiceOver says for the slots that are a picture.
    private var spoken: String {
        if let words { return words.title }
        if let first, !hideNames, let more = Wording.andMore(count - 1) { return "\(first.name), \(more)" }
        return (hideNames ? nil : first?.name) ?? Wording.peopleToday(count)
    }

    var body: some View {
        content.containerBackground(for: .widget) { Color.clear }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryRectangular: rectangular
        case .accessoryCorner: corner
        case .accessoryInline: inline
        default: circular
        }
    }

    /// The ring for the first person, a tick when everyone is done, a dotted circle otherwise.
    @ViewBuilder
    private func mark(size: CGFloat) -> some View {
        if let first, words == nil {
            if hideNames {
                Text("\(count)").font(.system(size: size * 0.5, weight: .semibold, design: .rounded))
            } else {
                WarmthRing(fraction: first.warmth(today: entry.today), initials: first.initials, size: size, oneColour: .primary)
            }
        } else {
            Image(systemName: isDone ? "checkmark" : "circle.dotted").font(.system(size: size * 0.46, weight: .semibold))
        }
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            mark(size: 44)
        }
        .widgetAccentable()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private var corner: some View {
        mark(size: 30)
            .widgetAccentable()
            .widgetLabel(words?.title ?? Wording.peopleToday(count))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
    }

    @ViewBuilder
    private var inline: some View {
        if let words {
            Text(words.title)
        } else {
            Label(Wording.peopleToday(count), systemImage: "circle.dotted")
        }
    }

    private var rectangular: some View {
        HStack(spacing: 8) {
            if let first, words == nil, !hideNames {
                WarmthRing(fraction: first.warmth(today: entry.today), initials: first.initials, size: 36, oneColour: .primary)
                    .widgetAccentable()
            }
            VStack(alignment: .leading, spacing: 0) {
                if let words {
                    Text(words.title).font(.headline).widgetAccentable()
                    if let detail = words.detail { Text(detail).font(.footnote).opacity(0.86) }
                } else if hideNames {
                    Text(Wording.peopleToday(count)).font(.headline).widgetAccentable()
                    Text("Open Been a While to see your list.").font(.footnote).opacity(0.86)
                } else if let first {
                    Text(first.name).font(.headline).lineLimit(1)
                    Text(Wording.andMore(count - 1) ?? first.ago(today: entry.today))
                        .font(.footnote).opacity(0.86).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Round", as: .accessoryCircular) { FaceWidget() } timeline: { FaceEntry.sample }
#Preview("Wide", as: .accessoryRectangular) { FaceWidget() } timeline: { FaceEntry.sample }
