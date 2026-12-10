import SwiftUI
import KeepInTouchCore

/// The Ember look: warm paper, one coral accent. Each colour has a light and a dark value, and a
/// stronger pair that the system picks when Increase Contrast is on. Text is never coloured;
/// the accent is for the ring and for things you can tap.
enum Ember {
    static let page = Color.adaptive(0xFAF6F1, 0x14110F)
    static let card = Color.adaptive(0xFFFFFF, 0x221D19)
    static let text = Color.adaptive(0x1C1917, 0xF7F1EA)
    static let secondary = Color.adaptive(0x6B635A, 0xB0A69B, contrast: 0x544D45, 0xCFC6BC)
    static let muted = Color.adaptive(0x6F665D, 0x998F85, contrast: 0x544D45, 0xCFC6BC)
    static let line = Color.adaptive(0xEEE6DC, 0x2E2722, contrast: 0xB5AA9E, 0x5A5048)
    static let ring = Color.adaptive(0xD9480F, 0xFF7A3D, contrast: 0x6E260C, 0xFFBE9A)
    static let track = Color.adaptive(0xE6D8CA, 0x54483E, contrast: 0x948A80, 0x746B62)
    /// Outlines: an unticked circle, the dashed ring, card edges under Increase Contrast.
    static let edge = Color.adaptive(0x8A8076, 0x80766C, contrast: 0x544D45, 0xCFC6BC)
    static let accent = Color.adaptive(0xB5390A, 0xFF8A50, contrast: 0x8A2B08, 0xFFB088)
    static let button = Color.adaptive(0xB5390A, 0xFF7A3D, contrast: 0x8A2B08, 0xFFB088)
    static let onButton = Color.adaptive(0xFFFFFF, 0x1C120C)
    static let field = Color.adaptive(0xEFE7DD, 0x2A2420)
    /// The fill of a secondary button.
    static let quiet = Color.adaptive(0xF1E7DC, 0x2E2722)
    static let danger = Color.adaptive(0xC4261D, 0xFF6B5E)
    static let toast = Color.adaptive(0x2A2420, 0x3A322C)
    static let onToast = Color.adaptive(0xF7F1EA, 0xF7F1EA)

    static let cardCorner: CGFloat = 26
    static let margin: CGFloat = 16
}

/// The ring around a person. Full right after you've been in touch, empty with an ember dot at
/// twelve o'clock when it's time, dashed when no date is known. It is only ever drawn for a person.
struct WarmthRing: View {
    /// The share of the interval left; `nil` draws the dashed ring.
    let fraction: Double?
    let initials: String
    var size: CGFloat = 52
    /// One colour for everything, where the system allows only one: the Lock Screen, a tinted
    /// Home Screen. The track is the same colour, fainter, so shape carries the meaning.
    var oneColour: Color?

    var body: some View {
        let width = max(4, size * 0.09)
        let ring = oneColour ?? Ember.ring
        let track = oneColour?.opacity(0.3) ?? Ember.track
        ZStack {
            if let fraction {
                Circle().stroke(track, lineWidth: width)
                if fraction > 0.02 {
                    Circle().trim(from: 0, to: min(fraction, 0.999))
                        .stroke(ring, style: StrokeStyle(lineWidth: width, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                } else {
                    Circle().fill(ring).frame(width: width, height: width)
                        .offset(y: -(size - width) / 2)
                }
            } else {
                Circle().stroke(oneColour?.opacity(0.6) ?? Ember.edge,
                                style: StrokeStyle(lineWidth: max(2, width * 0.55), lineCap: .round,
                                                   dash: [width * 0.5, width * 1.3]))
            }
            Text(initials)
                .font(.system(size: size * 0.29, weight: .semibold))
                .foregroundStyle(oneColour ?? Ember.secondary)
                .minimumScaleFactor(0.6).lineLimit(1)
                .padding(width + 4)
        }
        .padding(width / 2)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The card surface used across the app. Under Increase Contrast it gains an outline.
private struct CardSurface: ViewModifier {
    var padding: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Ember.cardCorner, style: .continuous)
        content
            .padding(padding)
            .background(Ember.card, in: shape)
            .overlay { if contrast == .increased { shape.strokeBorder(Ember.edge, lineWidth: 1.5) } }
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardSurface(padding: padding)) }

    /// A card holding several rows with hairlines between them.
    func rowsCard() -> some View {
        self.padding(.horizontal, 18).padding(.vertical, 2).modifier(CardSurface(padding: 0))
    }
}

/// The one coral button on a screen.
struct MainButtonStyle: ButtonStyle {
    var fill: Color = Ember.button
    var label: Color = Ember.onButton
    /// False where buttons sit side by side, on iPad and Mac: the button is as wide as its label.
    var fullWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(label)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 28)
            .padding(.vertical, fullWidth ? 13 : 9).padding(.horizontal, fullWidth ? 18 : 20)
            .background(fill, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(Capsule())
    }
}

/// Every other full-width button.
struct QuietButtonStyle: ButtonStyle {
    var fill: Color = Ember.quiet
    var fullWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(Ember.text)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 28)
            .padding(.vertical, fullWidth ? 13 : 9).padding(.horizontal, fullWidth ? 18 : 20)
            .background(fill, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule())
    }
}

extension ButtonStyle where Self == MainButtonStyle {
    static var main: MainButtonStyle { MainButtonStyle() }
    static var remove: MainButtonStyle { MainButtonStyle(fill: Ember.danger, label: .white) }
    static var mainFitted: MainButtonStyle { MainButtonStyle(fullWidth: false) }
}

extension ButtonStyle where Self == QuietButtonStyle {
    static var quiet: QuietButtonStyle { QuietButtonStyle() }
    static var quietOnPage: QuietButtonStyle { QuietButtonStyle(fill: Ember.card) }
    static var quietFitted: QuietButtonStyle { QuietButtonStyle(fill: Ember.card, fullWidth: false) }
}

/// The words the app uses for time. Each is a whole sentence or phrase, never built from pieces,
/// so every language can word it its own way.
enum Wording {
    /// "5 months ago". Used where space is short.
    static func ago(_ e: Elapsed) -> String {
        switch e {
        case .today: String(localized: "Today")
        case .yesterday: String(localized: "Yesterday")
        case .days(let n): String(localized: "\(n) days ago")
        case .weeks(let n): String(localized: "\(n) weeks ago")
        case .months(let n): String(localized: "\(n) months ago")
        case .years(let n): n == 1 ? String(localized: "1 year ago") : String(localized: "\(n) years ago")
        }
    }

    /// "Last in touch 5 months ago".
    static func lastInTouch(_ e: Elapsed) -> String {
        switch e {
        case .today: String(localized: "In touch today")
        case .yesterday: String(localized: "Last in touch yesterday")
        case .days(let n): String(localized: "Last in touch \(n) days ago")
        case .weeks(let n): String(localized: "Last in touch \(n) weeks ago")
        case .months(let n): String(localized: "Last in touch \(n) months ago")
        case .years(let n): n == 1 ? String(localized: "Last in touch 1 year ago") : String(localized: "Last in touch \(n) years ago")
        }
    }

    /// "3 people", "1 person".
    static func people(_ n: Int) -> String {
        n == 1 ? String(localized: "1 person") : String(localized: "\(n) people")
    }

    static func justAdded() -> String { String(localized: "Just added") }

    /// "Birthday today", "Birthday tomorrow", "Birthday · Friday". Nothing when it's a week or more away.
    static func birthday(in days: Int, from today: Day) -> String? {
        switch days {
        case 0: return String(localized: "Birthday today")
        case 1: return String(localized: "Birthday tomorrow")
        case 2...6:
            let weekday = today.adding(days: days).date().formatted(.dateTime.weekday(.wide))
            return String(localized: "Birthday · \(weekday)")
        default: return nil
        }
    }

    /// "14 March".
    static func monthDay(month: Int, day: Int) -> String? {
        guard let date = Calendar.current.date(from: DateComponents(year: 2000, month: month, day: day)) else { return nil }
        return date.formatted(.dateTime.day().month(.wide))
    }

    /// "28 June", or with the year when it isn't this one.
    static func date(_ day: Day, today: Day) -> String {
        let sameYear = day.iso.prefix(4) == today.iso.prefix(4)
        return day.date().formatted(sameYear ? .dateTime.day().month(.wide) : .dateTime.day().month(.wide).year())
    }
}

// Groups and paces in words. The rules package only knows the numbers.
extension Tier {
    /// The group's name as shown in the app.
    var label: String {
        switch self {
        case .a: String(localized: "Family", comment: "Name of a group of people")
        case .b: String(localized: "Close friends", comment: "Name of a group of people")
        case .c: String(localized: "Colleagues", comment: "Name of a group of people")
        case .d: String(localized: "Other", comment: "Name of a group of people: everyone who is not family, a close friend or a colleague")
        }
    }
}

extension Cadences {
    /// "Every 3 weeks", "Every 2 months", "Every year": how often someone comes up.
    static func every(days n: Int) -> String {
        let p = parts(days: n)
        switch (p.unit, p.count) {
        case (.day, 1): return String(localized: "Every day")
        case (.day, let n): return String(localized: "Every \(n) days")
        case (.week, 1): return String(localized: "Every week")
        case (.week, let n): return String(localized: "Every \(n) weeks")
        case (.month, 1): return String(localized: "Every month")
        case (.month, let n): return String(localized: "Every \(n) months")
        case (.year, 1): return String(localized: "Every year")
        case (.year, let n): return String(localized: "Every \(n) years")
        }
    }

    /// "about 3 weeks", "about 2 months", "about a year". Only ever used to finish the sentence
    /// "The next reminder is in …", so each language words it to fit there.
    static func about(days n: Int) -> String {
        let p = parts(days: n)
        let fits: StaticString = "Finishes the sentence “The next reminder is in …”"
        switch (p.unit, p.count) {
        case (.day, 1): return String(localized: "about a day", comment: fits)
        case (.day, let n): return String(localized: "about \(n) days", comment: fits)
        case (.week, 1): return String(localized: "about a week", comment: fits)
        case (.week, let n): return String(localized: "about \(n) weeks", comment: fits)
        case (.month, 1): return String(localized: "about a month", comment: fits)
        case (.month, let n): return String(localized: "about \(n) months", comment: fits)
        case (.year, 1): return String(localized: "about a year", comment: fits)
        case (.year, let n): return String(localized: "about \(n) years", comment: fits)
        }
    }

    func title(for tier: Tier) -> String { Cadences.every(days: days(for: tier)) }
}

extension Wording {
    /// Initials for the ring, by the system's own rules for names: "AR" for Aditi Rao, the family
    /// name for names written in Chinese, Japanese or Korean, one letter for a single name.
    static func initials(for name: String) -> String {
        let formatter = PersonNameComponentsFormatter()
        formatter.style = .abbreviated
        if let parts = formatter.personNameComponents(from: name) {
            let short = formatter.string(from: parts)
            if !short.isEmpty { return short }
        }
        return String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
    }

    /// "5 months ago", or "Just added" when no date is known.
    static func ago(since last: Day?, today: Day) -> String {
        guard let last else { return justAdded() }
        return ago(Elapsed(days: last.days(until: today)))
    }

    /// "1 person today", "3 people today".
    static func peopleToday(_ n: Int) -> String {
        n == 1 ? String(localized: "1 person today") : String(localized: "\(n) people today")
    }

    /// "and 2 more people", under the first person's name. Nothing when they are the only one.
    static func andMore(_ others: Int) -> String? {
        switch others {
        case ..<1: nil
        case 1: String(localized: "and 1 more person")
        default: String(localized: "and \(others) more people")
        }
    }

    static func everyoneDone() -> String { String(localized: "That's everyone for today") }

    /// "Back in touch with 3 people".
    static func backInTouch(with n: Int) -> String {
        n == 1 ? String(localized: "Back in touch with 1 person") : String(localized: "Back in touch with \(n) people")
    }

    static func noOneToday() -> String { String(localized: "No one today") }

    /// "Next list tomorrow", "Next list on Friday", "Next list on 16 December".
    static func nextList(on next: Day, from day: Day) -> String {
        let away = day.days(until: next)
        if away == 1 { return String(localized: "Next list tomorrow") }
        if away < 7 { return String(localized: "Next list on \(next.date().formatted(.dateTime.weekday(.wide)))") }
        return String(localized: "Next list on \(date(next, today: day))")
    }
}
