import SwiftData
import SwiftUI
import KeepInTouchCore

/// One person: how long it has been, the ways to reach them, and what you noted last time.
struct PersonView: View {
    @Bindable var person: Person
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.cadences) private var cadences
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(LaterCenter.self) private var laterCenter
    @Environment(\.shownPerson) private var shown
    @AppStorage(Keys.countryCode) private var countryCode = "1"
    @State private var draft: ContactDraft?
    @State private var editing = false
    @State private var removing = false
    @State private var showingContact = false

    /// iPad and Mac: beside the list, with room to lay things out side by side.
    private var wide: Bool { shown != nil }

    var body: some View {
        let today = Day.today()
        let reach = person.reachOptions(countryCode: countryCode)
        let large = typeSize.isAccessibilitySize
        ScrollView {
            VStack(spacing: 0) {
                if wide && !large {
                    wideHeader(today: today)
                    wideButtons(reach)
                } else {
                    header(today: today, large: large)
                    buttons(reach, large: large)
                }
                lastTime(today: today)
                details(reach: reach)
            }
            // A comfortable line length on a big screen, kept to the leading side like the board.
            .frame(maxWidth: wide ? 640 : .infinity)
            .padding(.horizontal, wide ? 12 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Ember.page)
        .inlineTitle()
        .toolbar {
            if wide {
                ToolbarItem(placement: .primaryAction) {
                    Button("I got in touch") { draft = ContactDraft(person: person) }
                }
                // Its own button, apart from "…", as on the board.
                ToolbarSpacer(.fixed, placement: .primaryAction)
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button { laterCenter.later(person); close() } label: {
                        Label("Later", systemImage: "clock")
                        Text("Comes back in 1 week")
                    }
                    Button("Edit", systemImage: "pencil") { editing = true }
                    if person.contactIdentifier != nil {
                        Button("Open in Contacts", systemImage: "person.crop.rectangle") { showingContact = true }
                    }
                    Button("Remove", systemImage: "trash", role: .destructive) { removing = true }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("More")
            }
        }
        .sheet(item: $draft) { GotInTouchSheet(draft: $0) }
        .sheet(isPresented: $editing) { EditPersonView(person: person) { removing = true } }
        .sheet(isPresented: $removing) {
            RemoveSheet(name: person.name) {
                // Leave this screen first: it can't be drawn for someone who is gone.
                close()
                context.delete(person)
            }
        }
        .contactCard(isPresented: $showingContact, identifier: person.contactIdentifier)
    }

    /// Leaves this person's screen: back on iPhone, nobody on show on iPad and Mac.
    private func close() {
        if let shown { shown.wrappedValue = nil } else { dismiss() }
    }

    private func open(_ reach: Reach) {
        openURL(reach.url)
        draft = ContactDraft(person: person, channel: reach.channel, asking: true)
    }

    // MARK: iPhone: everything stacked and centred

    private func header(today: Day, large: Bool) -> some View {
        VStack(alignment: large ? .leading : .center, spacing: 0) {
            WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials, size: 96)
            Text(person.name).font(.title.bold()).foregroundStyle(Ember.text)
                .multilineTextAlignment(large ? .leading : .center)
                .padding(.top, 8)
            Text(person.timeLine(today: today)).font(.body).foregroundStyle(Ember.secondary)
                .padding(.top, 2)
            Group {
                if large {
                    VStack(alignment: .leading) { Text(person.tier.label); Text(Cadences.every(days: person.interval(cadences))) }
                } else {
                    Text(person.paceLine(cadences))
                }
            }
            .font(.footnote).foregroundStyle(Ember.muted)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: large ? .leading : .center)
        .padding(.horizontal, 22)
        .accessibilityElement(children: .combine)
    }

    private func buttons(_ reach: [Reach], large: Bool) -> some View {
        VStack(spacing: 10) {
            if let first = reach.first {
                Button { open(first) } label: { Label(first.title, systemImage: first.icon) }
                    .buttonStyle(.main)
                let others = Array(reach.dropFirst())
                if !others.isEmpty {
                    if large {
                        ForEach(others) { r in Button(r.title) { open(r) }.buttonStyle(.quietOnPage) }
                    } else {
                        HStack(spacing: 10) { ForEach(others) { tile($0) } }
                    }
                }
                // On iPad and Mac this button is in the toolbar.
                if !wide { Button("I got in touch") { draft = ContactDraft(person: person) }.buttonStyle(.quiet) }
            } else if !wide {
                Button("I got in touch") { draft = ContactDraft(person: person) }.buttonStyle(.main)
            }
        }
        .padding(.horizontal, Ember.margin).padding(.top, 16)
    }

    // MARK: iPad and Mac: the ring beside the name, the ways to reach them in one row

    private func wideHeader(today: Day) -> some View {
        HStack(spacing: 22) {
            WarmthRing(fraction: person.warmth(today: today, cadences: cadences), initials: person.initials, size: 96)
            VStack(alignment: .leading, spacing: 3) {
                Text(person.name).font(.largeTitle.bold()).foregroundStyle(Ember.text)
                Text(person.timeLine(today: today)).font(.title3).foregroundStyle(Ember.secondary)
                Text(person.paceLine(cadences)).font(.subheadline).foregroundStyle(Ember.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Ember.margin).padding(.top, 12)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func wideButtons(_ reach: [Reach]) -> some View {
        if !reach.isEmpty {
            // Side by side where they fit; the stacked iPhone buttons where they don't.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    ForEach(Array(reach.enumerated()), id: \.element.id) { index, r in
                        if index == 0 {
                            Button { open(r) } label: { Label(r.title, systemImage: r.icon) }
                                .buttonStyle(.mainFitted)
                        } else {
                            Button { open(r) } label: {
                                Label { Text(r.title) } icon: { Image(systemName: r.icon).foregroundStyle(Ember.accent) }
                            }
                            .buttonStyle(.quietFitted)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Ember.margin).padding(.top, 22)
                buttons(reach, large: false)
            }
        }
    }

    private func tile(_ reach: Reach) -> some View {
        Button { open(reach) } label: {
            VStack(spacing: 3) {
                Image(systemName: reach.icon).font(.system(size: 19, weight: .medium)).foregroundStyle(Ember.accent)
                Text(reach.title).font(.footnote.weight(.semibold)).foregroundStyle(Ember.text).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, 8)
            .background(Ember.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func lastTime(today: Day) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let note = person.lastNote {
                Text("Last time · \(Wording.date(note.day, today: today))")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
                Text(note.text).font(.body).foregroundStyle(Ember.text)
            } else {
                Text("Last time").font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
                Text("Nothing noted yet. After you've been in touch, you can add a line to remember for next time.")
                    .font(.body).foregroundStyle(Ember.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .padding(.horizontal, Ember.margin).padding(.top, 14)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func details(reach: [Reach]) -> some View {
        let birthday = Wording.monthDay(month: person.birthdayMonth, day: person.birthdayDay)
        let times = person.history.count
        VStack(spacing: 0) {
            if let birthday {
                ValueRow(label: String(localized: "Birthday"), value: birthday, chevron: false).padding(.vertical, 10)
            } else {
                Button { editing = true } label: {
                    ValueRow(label: String(localized: "Birthday"), value: String(localized: "Add"))
                }
                .padding(.vertical, 10)
            }
            if !person.howMet.isEmpty {
                Divider().overlay(Ember.line)
                ValueRow(label: String(localized: "How you met"), value: person.howMet, chevron: false).padding(.vertical, 10)
            }
            if times > 1 {
                Divider().overlay(Ember.line)
                NavigationLink { HistoryView(person: person) } label: {
                    ValueRow(label: String(localized: "History"), value: "\(times)")
                }
                .padding(.vertical, 10)
            }
            if reach.isEmpty {
                Divider().overlay(Ember.line)
                Button { editing = true } label: {
                    ValueRow(label: String(localized: "Add a phone number or email"))
                }
                .padding(.vertical, 10)
            }
        }
        .buttonStyle(.plain)
        .rowsCard()
        .padding(.horizontal, Ember.margin)
        .padding(.top, 10).padding(.bottom, 30)
    }
}

/// Asks before removing someone, and says what is kept.
struct RemoveSheet: View {
    let name: String
    var onRemove: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text(name).font(.footnote.weight(.semibold)).foregroundStyle(Ember.muted)
            Text("Remove from Been a While?").font(.title2.bold()).foregroundStyle(Ember.text)
                .multilineTextAlignment(.center)
            Text("Your notes and dates for this person are deleted on all your devices. They stay in your contacts.")
                .font(.subheadline).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
                .padding(.top, 6).padding(.bottom, 18)
            Button("Remove") { dismiss(); onRemove() }.buttonStyle(.remove)
            Button("Cancel") { dismiss() }.buttonStyle(.quiet).padding(.top, 10)
        }
        .padding(.horizontal, 20).padding(.top, 30).padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .presentationDetents([.height(330), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Ember.page)
    }
}

/// Every time you logged being in touch, newest first.
struct HistoryView: View {
    let person: Person
    @Environment(\.modelContext) private var context

    var body: some View {
        let today = Day.today()
        List {
            ForEach(person.history) { entry in
                VStack(alignment: .leading, spacing: 2) {
                    Text(Day(entry.date).map { Wording.date($0, today: today) } ?? entry.date)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Ember.text)
                    if !entry.note.isEmpty { Text(entry.note).font(.body).foregroundStyle(Ember.secondary) }
                }
                .listRowBackground(Ember.card)
            }
            .onDelete { offsets in
                let entries = person.history
                offsets.map { entries[$0] }.forEach(context.delete)
            }
        }
        .emberList()
        .navigationTitle("History")
        .inlineTitle()
    }
}

/// How often someone can come up, when they have their own pace.
enum Pace {
    static let choices = [7, 14, 21, 30, 60, 91, 182, 365]
}

/// Change a person's group, pace, dates and note. Name, phone and email come from Contacts
/// for people chosen from there, and are edited here for people added by hand.
struct EditPersonView: View {
    let person: Person
    var onRemove: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.cadences) private var cadences

    @State private var name = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var group = Tier.b
    @State private var ownPace = 0
    @State private var knowsLast = false
    @State private var last = Date()
    @State private var month = 0
    @State private var day = 0
    @State private var howMet = ""
    @State private var note = ""
    @State private var showingContact = false

    private var linked: Bool { person.contactIdentifier != nil }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    if linked {
                        HStack(spacing: 14) {
                            WarmthRing(fraction: person.warmth(today: .today(), cadences: cadences), initials: person.initials, size: 56)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(person.name).font(.title3.weight(.semibold)).foregroundStyle(Ember.text)
                                Text("Name, phone and email come from Contacts").font(.footnote).foregroundStyle(Ember.muted)
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 6, bottom: 0, trailing: 6))
                    } else {
                        TextField("Name", text: $name).textContentType(.name)
                        TextField("Phone", text: $phone).phoneEntry()
                        TextField("Email", text: $email).emailEntry()
                    }
                }
                Section {
                    Picker("Group", selection: $group) {
                        ForEach(Tier.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("How often", selection: $ownPace) {
                        Text("Same as group").tag(0)
                        ForEach(Pace.choices, id: \.self) { Text(Cadences.every(days: $0)).tag($0) }
                        if ownPace > 0 && !Pace.choices.contains(ownPace) { Text(Cadences.every(days: ownPace)).tag(ownPace) }
                    }
                    Toggle("I know when we were last in touch", isOn: $knowsLast)
                    if knowsLast {
                        DatePicker("Last in touch", selection: $last, in: ...Date(), displayedComponents: .date)
                    }
                } footer: {
                    // The group and its pace side by side, not in a sentence: a sentence around a
                    // group's name can't be worded well in every language.
                    if ownPace == 0 { Text(verbatim: "\(group.label) · \(cadences.title(for: group))").sectionNote() }
                }
                Section {
                    Picker("Birthday month", selection: $month) {
                        Text("Not set").tag(0)
                        ForEach(1...12, id: \.self) { Text(Calendar.current.monthSymbols[$0 - 1]).tag($0) }
                    }
                    if month > 0 {
                        Picker("Birthday day", selection: $day) {
                            ForEach(1...31, id: \.self) { Text("\($0)").tag($0) }
                        }
                    }
                    LabeledContent("How you met") {
                        TextField("Optional", text: $howMet).multilineTextAlignment(.trailing)
                    }
                }
                if person.lastNote != nil {
                    Section(heading: "Last time") {
                        TextField("What to remember for next time", text: $note, axis: .vertical).lineLimit(2...6)
                    }
                }
                Section {
                    if linked { Button("Open in Contacts") { showingContact = true } }
                    Button("Remove from Been a While", role: .destructive) {
                        dismiss()
                        onRemove()
                    }
                    .foregroundStyle(Ember.danger)
                }
                }
                .listRowBackground(Ember.card)
                .tint(Ember.secondary)
            }
            .emberList()
            .navigationTitle("Edit")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark") { save(); dismiss() }
                        .disabled(!linked && name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: load)
            .contactCard(isPresented: $showingContact, identifier: person.contactIdentifier)
        }
        .sheetSize()
    }

    private func load() {
        name = person.name; phone = person.phone; email = person.email
        group = person.tier; ownPace = person.ownPace
        knowsLast = person.lastDay != nil
        last = person.lastDay?.date() ?? Date()
        month = person.birthdayMonth; day = max(1, person.birthdayDay)
        howMet = person.howMet
        note = person.lastNote?.text ?? ""
    }

    private func save() {
        if !linked {
            person.name = name.trimmingCharacters(in: .whitespaces)
            person.phone = phone.trimmingCharacters(in: .whitespaces)
            person.email = email.trimmingCharacters(in: .whitespaces)
        }
        person.howMet = howMet.trimmingCharacters(in: .whitespaces)
        person.birthdayMonth = month
        person.birthdayDay = month > 0 ? day : 0
        if let entry = person.history.first(where: { !$0.note.isEmpty }) {
            entry.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let today = Day.today()
        let newLast = knowsLast ? Day(last) : nil
        if newLast != person.lastDay {
            person.lastContact = newLast?.iso
            if newLast == nil { person.nextContact = max(today, person.nextDay).iso }
        }
        person.tier = group
        person.changeOwnPace(to: ownPace, today: today)
    }
}
