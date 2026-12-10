#if os(macOS)
import AppKit
import SwiftData
import SwiftUI
import KeepInTouchCore

/// The item in the Mac menu bar, with the number of people on today's list beside it.
struct MenuBarLabel: View {
    @Query private var people: [Person]
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay

    var body: some View {
        let count = TodayList(people: people, today: .today(), perDay: perDay).shown.count
        Image(systemName: "circle.dotted")
        if count > 0 { Text("\(count)") }
    }
}

/// The panel under the menu bar item: today's list, with a circle to tap once you've been in touch.
struct MenuBarView: View {
    @Query private var people: [Person]
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay
    @Environment(\.modelContext) private var context
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let today = Day.today()
        let cadences = Keys.cadences()
        let list = TodayList(people: people, today: today, perDay: perDay)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Today")
                Spacer()
                if !list.shown.isEmpty { Text(Wording.people(list.shown.count)) }
            }
            .font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
            .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 6)

            if list.shown.isEmpty {
                Text(list.done.isEmpty ? "No one today" : "That's everyone for today")
                    .font(.headline).foregroundStyle(Ember.text)
                    .padding(.horizontal, 16).padding(.bottom, 12)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(list.shown) { person in
                            HStack(spacing: 10) {
                                WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials, size: 38)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(person.name).font(.callout.weight(.semibold)).foregroundStyle(Ember.text).lineLimit(1)
                                    Text(person.timeLine(today: today)).font(.footnote).foregroundStyle(Ember.muted)
                                }
                                Spacer(minLength: 8)
                                Button {
                                    person.logContact(on: today, channel: "Other", note: "", context: context)
                                } label: {
                                    Circle().strokeBorder(Ember.edge, lineWidth: 2).frame(width: 32, height: 32)
                                        .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("I got in touch")
                                .help("I got in touch")
                            }
                            .padding(.vertical, 8).padding(.horizontal, 16)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .frame(maxHeight: 380)
            }
            Divider().overlay(Ember.line).padding(.top, 4)
            VStack(alignment: .leading, spacing: 0) {
                item("Open Been a While") {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }
                item("Settings…") {
                    openSettings()
                    NSApp.activate(ignoringOtherApps: true)
                }
                item("Quit") { NSApp.terminate(nil) }
            }
            .padding(.vertical, 6)
        }
        .frame(width: 340)
        .background(Ember.card)
        .environment(\.cadences, cadences)
    }

    private func item(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.callout).foregroundStyle(Ember.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 6)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
#endif
