import SwiftUI
import KeepInTouchCore

/// Today's list. A row opens the person.
struct TodayScreen: View {
    @Environment(WatchStore.self) private var store
    @State private var path: [String] = []

    var body: some View {
        NavigationStack(path: $path) {
            content
                .navigationTitle { Text("Today").foregroundStyle(Ember.accent) }
                .navigationDestination(for: String.self) { PersonScreen(id: $0) }
        }
    }

    @ViewBuilder
    private var content: some View {
        let day = store.day
        if let words = day.words(today: store.today) {
            WordsScreen(title: words.title, detail: words.detail)
        } else {
            List(day.shown) { person in
                NavigationLink(value: person.id) {
                    PersonRow(person: person, today: store.today)
                }
                .listRowBackground(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Ember.card))
            }
        }
    }
}

/// One person on the list: the ring, the name, and how long it has been.
private struct PersonRow: View {
    let person: WatchPerson
    let today: Day

    var body: some View {
        HStack(spacing: 10) {
            WarmthRing(fraction: person.warmth(today: today), initials: "", size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(person.name).font(.headline).foregroundStyle(Ember.text).lineLimit(2)
                Text(person.birthdayTag(today: today) ?? person.ago(today: today))
                    .font(.footnote).foregroundStyle(Ember.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// A day with no one to show: words only, never a ring without a person.
private struct WordsScreen: View {
    let title: String
    let detail: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text(title).font(.headline).foregroundStyle(Ember.text)
                if let detail {
                    Text(detail).font(.footnote).foregroundStyle(Ember.secondary)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 6)
            .containerRelativeFrame(.vertical, alignment: .center)
            .accessibilityElement(children: .combine)
        }
    }
}

/// One person, with the two things you can do from the wrist. After either, the same screen
/// says what happened and offers Undo for a few seconds.
struct PersonScreen: View {
    let id: String
    @Environment(WatchStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var done: WatchStore.Done?
    @State private var saved = 0
    @State private var moved = 0

    var body: some View {
        ScrollView {
            if let done {
                result(done)
            } else if let person = store.person(id) {
                ask(person)
            }
        }
        .sensoryFeedback(.success, trigger: saved)
        .sensoryFeedback(.selection, trigger: moved)
        // Back to the list by itself, unless VoiceOver is reading the screen.
        .task(id: done?.action.id) {
            guard done != nil, !voiceOver else { return }
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled, done != nil { dismiss() }
        }
    }

    private func ask(_ person: WatchPerson) -> some View {
        VStack(spacing: 6) {
            VStack(spacing: 2) {
                WarmthRing(fraction: person.warmth(today: store.today), initials: person.initials, size: 48)
                Text(person.name).font(.headline).foregroundStyle(Ember.text)
                    .multilineTextAlignment(.center).padding(.top, 2)
                Text(person.ago(today: store.today)).font(.footnote).foregroundStyle(Ember.secondary)
                if let birthday = person.birthdayTag(today: store.today) {
                    Text(birthday).font(.footnote).foregroundStyle(Ember.secondary)
                }
            }
            .accessibilityElement(children: .combine)

            Button {
                done = store.gotInTouch(person)
                saved += 1
            } label: {
                Text("I got in touch").fontWeight(.semibold).foregroundStyle(Ember.onButton)
            }
            .buttonStyle(.borderedProminent).tint(Ember.button)
            .padding(.top, 4)

            Button("Later") {
                done = store.later(person)
                moved += 1
            }
            .buttonStyle(.bordered).tint(Ember.text)
            .accessibilityHint("Moves them off today's list for a week")
        }
        // The ring sits between the back button and the clock, so both buttons fit without scrolling.
        .padding(.top, -Self.raised)
    }

    private static let raised: CGFloat = 38

    private func result(_ done: WatchStore.Done) -> some View {
        VStack(spacing: 4) {
            Text(done.before.name).font(.headline).foregroundStyle(Ember.text)
            Text(line(done)).font(.footnote).foregroundStyle(Ember.secondary)
            Button("Undo") {
                store.undo(done)
                self.done = nil
                moved += 1
            }
            .buttonStyle(.bordered).tint(Ember.text)
            .padding(.top, 18)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 18)
    }

    private func line(_ done: WatchStore.Done) -> String {
        switch done.action.kind {
        case .later:
            let back = done.after.nextDay ?? store.today.adding(days: Later.days)
            return String(localized: "Back on \(Wording.date(back, today: store.today))")
        default:
            return String(localized: "Next reminder in \(Cadences.about(days: done.before.interval))")
        }
    }
}

#Preview("Today") {
    TodayScreen().environment(WatchStore.shared)
}
