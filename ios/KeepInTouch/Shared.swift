import SwiftData
import SwiftUI
import KeepInTouchCore

extension EnvironmentValues {
    /// How often each group comes up, set at the root from Settings so every label stays up to date.
    @Entry var cadences = Cadences.standard
    /// The selected tab, so a screen can switch to another one. Set by `RootView`.
    @Entry var currentTab: Binding<AppTab> = .constant(.today)
    /// On iPad and Mac, the person shown beside the list; set by `WideView`. On iPhone it is nil,
    /// and a person's screen is pushed instead. Screens ask this to know which layout they're in.
    @Entry var shownPerson: Binding<Person?>? = nil
}

/// Holds the last "Later", so the Undo bar can show over any screen.
@MainActor @Observable
final class LaterCenter {
    var undo: LaterUndo?

    func later(_ person: Person) {
        undo = person.later()
    }

    func undoLast() {
        guard let undo else { return }
        undo.person.undoLater(undo)
        self.undo = nil
    }
}

/// One way to reach a person: a link that opens Messages, Phone, WhatsApp or Mail with them filled in.
struct Reach: Identifiable {
    enum Kind: String { case message, call, whatsApp, email }
    let kind: Kind
    let url: URL
    var id: String { kind.rawValue }

    var title: String {
        switch kind {
        case .message: String(localized: "Message")
        case .call: String(localized: "Call")
        case .whatsApp: String(localized: "WhatsApp")
        case .email: String(localized: "Email")
        }
    }

    var icon: String {
        switch kind {
        case .message: "message"
        case .call: "phone"
        case .whatsApp: "bubble.left.and.text.bubble.right"
        case .email: "envelope"
        }
    }

    /// What is saved with the contact when it's logged.
    var channel: String {
        switch kind {
        case .message: "Message"
        case .call: "Call"
        case .whatsApp: "WhatsApp"
        case .email: "Email"
        }
    }
}

extension Person {
    /// The ways to reach this person, most useful first. The first is the main button.
    func reachOptions(countryCode: String) -> [Reach] {
        var out: [Reach] = []
        if let u = ReachOut.message(phone: phone) { out.append(Reach(kind: .message, url: u)) }
        if let u = ReachOut.call(phone: phone) { out.append(Reach(kind: .call, url: u)) }
        if let u = ReachOut.whatsApp(phone: phone, defaultCountryCode: countryCode) { out.append(Reach(kind: .whatsApp, url: u)) }
        if let u = ReachOut.email(email) { out.append(Reach(kind: .email, url: u)) }
        return out
    }

    /// "Aditi" from "Aditi Rao"; the whole name when it can't be split.
    var firstName: String {
        let formatter = PersonNameComponentsFormatter()
        if let given = formatter.personNameComponents(from: name)?.givenName, !given.isEmpty { return given }
        return name
    }
}

/// The contact sheet's starting point: who, how they were reached, and whether the app is asking.
struct ContactDraft: Identifiable {
    let id = UUID()
    let person: Person
    var channel: String = "Other"
    /// True when you've just come back from Messages, Phone, WhatsApp or Mail.
    var asking = false
}

/// A small pill beside a name, such as "Birthday · Friday".
struct Tag: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Ember.secondary)
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(Ember.quiet, in: Capsule())
    }
}

/// A person on today's list: ring, name, how long it has been, the last note, and a way to reach them.
struct PersonCard: View {
    let person: Person
    let today: Day
    var onReach: (Reach) -> Void

    @Environment(\.cadences) private var cadences
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(Keys.countryCode) private var countryCode = "1"

    var body: some View {
        let reach = person.reachOptions(countryCode: countryCode).first
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    ring
                    words
                    if let reach {
                        Button(reach.title) { onReach(reach) }.buttonStyle(.quiet)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 14) {
                    ring
                    words
                    Spacer(minLength: 0)
                    if let reach {
                        Button { onReach(reach) } label: {
                            Image(systemName: reach.icon)
                                .font(.system(size: 19, weight: .medium))
                                .foregroundStyle(Ember.accent)
                                .frame(width: 44, height: 44)
                                .background(Ember.quiet, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(reach.title)
                    }
                }
            }
        }
        .card()
    }

    private var ring: some View {
        WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials,
                   size: typeSize.isAccessibilitySize ? 64 : 52)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            let tag = person.birthdayTag(today: today)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { name; if let tag { Tag(text: tag) } }
                VStack(alignment: .leading, spacing: 3) { name; if let tag { Tag(text: tag) } }
            }
            Text(person.timeLine(today: today)).font(.subheadline).foregroundStyle(Ember.secondary)
            if let note = person.lastNote {
                Text("Last time: \(note.text)").font(.footnote).foregroundStyle(Ember.muted)
                    .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
            }
        }
    }

    private var name: some View {
        Text(person.name).font(.headline).foregroundStyle(Ember.text)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension Person {
    /// What VoiceOver reads for a card or row: one sentence at a time, with the time in words.
    func spokenSummary(today: Day) -> String {
        var parts = [name, timeLine(today: today)]
        if let note = lastNote { parts.append(String(localized: "Last time: \(note.text)")) }
        if let tag = birthdayTag(today: today) { parts.append(tag.replacingOccurrences(of: " · ", with: " ")) }
        return parts.joined(separator: ". ")
    }
}

/// A person in a list: a smaller ring, the name, and the short time.
struct PersonRow: View {
    let person: Person
    let today: Day
    @Environment(\.cadences) private var cadences

    var body: some View {
        HStack(spacing: 12) {
            WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials, size: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(person.name).font(.headline).foregroundStyle(Ember.text)
                Text(person.shortTime(today: today)).font(.footnote).foregroundStyle(Ember.muted)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(person.spokenSummary(today: today))
    }
}

/// The title at the head of a list on iPad and Mac, under the search field as on the board.
/// (The system's own big title is unreliable in a column beside a sidebar: the first list shown
/// at launch gets a small one.) It draws nothing on iPhone, which has the system's title.
struct ColumnTitle: View {
    let title: String
    var subtitle: String = ""
    @Environment(\.shownPerson) private var shown

    var body: some View {
        if shown != nil {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.largeTitle.bold()).foregroundStyle(Ember.text)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.subheadline).foregroundStyle(Ember.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .listRowInsets(EdgeInsets(top: 2, leading: 22, bottom: 8, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }
    }
}

/// A row that opens a person: pushed on iPhone, shown beside the list on iPad and Mac, where the
/// row of the person on show is marked.
struct PersonLink<Label: View>: View {
    let person: Person
    @ViewBuilder var label: Label
    @Environment(\.shownPerson) private var shown

    var body: some View {
        if let shown {
            let selected = shown.wrappedValue === person
            Button { shown.wrappedValue = person } label: {
                label.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowSeparator(.hidden)
            .listRowBackground(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? Ember.quiet : .clear)
                    .padding(.horizontal, 8)
            )
            .accessibilityAddTraits(selected ? .isSelected : [])
        } else {
            NavigationLink(value: person) { label }
                .listRowBackground(Ember.card)
        }
    }
}

extension PersonLink where Label == PersonRow {
    init(person: Person, today: Day) {
        self.init(person: person) { PersonRow(person: person, today: today) }
    }
}

/// The bar that appears after "Later": who, when they come back, and Undo.
struct LaterBar: View {
    let undo: LaterUndo
    let today: Day
    var onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(undo.person.name).font(.callout.weight(.semibold))
                Text("Back on \(Wording.date(undo.returns, today: today))").font(.footnote).opacity(0.8)
            }
            Spacer(minLength: 8)
            Button("Undo", action: onUndo)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 18).frame(minHeight: 44)
                .background(.white.opacity(0.16), in: Capsule())
                .buttonStyle(.plain)
        }
        .foregroundStyle(Ember.onToast)
        .padding(.leading, 18).padding(.trailing, 10).padding(.vertical, 10)
        .background(Ember.toast, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
        .padding(.horizontal, Ember.margin)
        .accessibilityElement(children: .contain)
    }
}

/// "Did you get in touch?" Asked when you come back from Messages, Phone, WhatsApp or Mail, and
/// also opened by "I got in touch". Saving records the day and an optional note for next time.
struct GotInTouchSheet: View {
    let draft: ContactDraft
    @State private var when = Date()
    @State private var note = ""
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.cadences) private var cadences
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.shownPerson) private var shown

    /// On iPad and Mac.
    private var wide: Bool { shown != nil }

    var body: some View {
        let person = draft.person
        let next = Cadences.about(days: person.interval(cadences))
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(person.name).font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
                    .padding(.top, 26)
                Text(draft.asking ? "Did you get in touch?" : "When were you in touch?")
                    .font(.title2.bold()).foregroundStyle(Ember.text)
                    .padding(.trailing, 44)
                Text(draft.asking ? "If so, the next reminder is in \(next)." : "The next reminder is in \(next).")
                    .font(.subheadline).foregroundStyle(Ember.secondary)
                    .padding(.top, 4).padding(.bottom, 16)

                ViewThatFits(in: .horizontal) {
                    HStack { Text("When"); Spacer(); picker }
                    VStack(alignment: .leading, spacing: 6) { Text("When"); picker }
                }
                .foregroundStyle(Ember.text)
                .card(padding: 14)

                Text("Anything to remember for next time?")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
                    .padding(.top, 16).padding(.bottom, 6).padding(.leading, 4)
                TextField("Optional", text: $note, axis: .vertical)
                    .lineLimit(2...5)
                    .foregroundStyle(Ember.text)
                    .card(padding: 14)

                if typeSize.isAccessibilitySize {
                    Button(draft.asking ? "Not yet" : "Cancel") { dismiss() }
                        .buttonStyle(.quiet).padding(.top, 16)
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Ember.text)
                    .frame(width: 44, height: 44)
                    .background(Ember.card, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
            .padding(.top, 14).padding(.trailing, 16)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button(draft.asking ? "Yes, I did" : "Save") {
                    person.logContact(on: Day(when), channel: draft.channel, note: note, context: context)
                    dismiss()
                }
                .buttonStyle(.main)
                if !typeSize.isAccessibilitySize {
                    Button(draft.asking ? "Not yet" : "Cancel") { dismiss() }.buttonStyle(.quiet)
                }
            }
            .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
            .background(Ember.page)
        }
        .background(Ember.page)
        // A phone needs most of its height for this; an iPad needs only what the sheet holds.
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [wide ? .height(520) : .fraction(0.7), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Ember.page)
        .sheetSize()
    }

    private var picker: some View {
        DatePicker("When", selection: $when, in: ...Date(), displayedComponents: .date)
            .labelsHidden()
    }
}

extension View {
    /// A list row with no separator or background of its own, for card-style rows.
    func cardRow(top: CGFloat = 5, bottom: CGFloat = 5) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: Ember.margin, bottom: bottom, trailing: Ember.margin))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }

    /// The page look for a list: warm paper, no system background.
    func emberList() -> some View {
        scrollContentBackground(.hidden).background(Ember.page)
    }

    /// For the small text above and below a group of rows. The system's grey is too faint on the
    /// paper background (about 3.3 to 1); this is 5.6 to 1.
    func sectionNote() -> some View {
        foregroundStyle(Ember.secondary)
    }
}

extension Section where Parent == Text, Content: View, Footer == EmptyView {
    /// A group of rows with a heading that is dark enough to read on the paper background.
    init(heading: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(content: content, header: { Text(heading).foregroundStyle(Ember.secondary) })
    }
}

/// A search field that stays in view, for screens where finding a name is the main job.
struct SearchField: View {
    let prompt: LocalizedStringKey
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Ember.muted).accessibilityHidden(true)
            TextField(prompt, text: $text)
                .foregroundStyle(Ember.text)
                .autocorrectionDisabled()
                .noCapitals()
                .submitLabel(.search)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Ember.edge)
                        .frame(width: 30, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear")
            }
        }
        .font(.body)
        .padding(.horizontal, 16)
        .frame(minHeight: 46)
        .background(Ember.field, in: Capsule())
    }
}

/// A row inside a card with a label, a value and a chevron, used for "Coming up" and similar.
struct ValueRow: View {
    let label: String
    var value: String = ""
    var chevron = true

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { Text(label); Spacer(minLength: 12); trailing }
            VStack(alignment: .leading, spacing: 2) { Text(label); trailing }
        }
        .font(.body)
        .foregroundStyle(Ember.text)
        .frame(minHeight: 30)
        .contentShape(Rectangle())
    }

    private var trailing: some View {
        HStack(spacing: 6) {
            if !value.isEmpty { Text(value).foregroundStyle(Ember.secondary) }
            if chevron {
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Ember.edge)
                    .accessibilityHidden(true)
            }
        }
    }
}
