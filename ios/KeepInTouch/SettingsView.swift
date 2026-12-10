import CloudKit
#if os(macOS)
import ServiceManagement
#endif
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import KeepInTouchCore

struct SettingsView: View {
    /// Set when Settings is a sheet (iPad), which then needs its own way out.
    var onDone: (() -> Void)?

    @AppStorage(Keys.reminderOn) private var reminderOn = false
    @AppStorage(Keys.reminderMinutes) private var reminderMinutes = Keys.defaultReminderMinutes
    @AppStorage(Keys.perDay) private var perDay = Keys.defaultPerDay
    @AppStorage(Keys.hideNames) private var hideNames = false
    @AppStorage(Keys.countryCode) private var countryCode = "1"
    @AppStorage(Keys.iCloudSync) private var iCloudSync = true
    #if os(macOS)
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginMessage: String?
    #endif
    @State private var remindersBlocked = false

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    NavigationLink { GroupsSettings() } label: {
                        LabeledContent("Groups and how often", value: "\(Tier.allCases.count)")
                    }
                    Toggle("Daily reminder", isOn: $reminderOn)
                        .onChange(of: reminderOn) { _, on in
                            guard on else { return }
                            Task {
                                if await Reminders.requestPermission() { return }
                                reminderOn = false
                                remindersBlocked = true
                            }
                        }
                    if reminderOn {
                        DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    }
                    Stepper(value: $perDay, in: 1...15) {
                        // One above the other, so the row still reads at the largest text sizes.
                        VStack(alignment: .leading, spacing: 2) {
                            Text("People per day")
                            Text("Up to \(perDay)").font(.subheadline).foregroundStyle(Ember.secondary)
                        }
                    }
                } footer: {
                    if remindersBlocked {
                        Text("Notifications are turned off for Been a While. Turn them on in the Settings app, then try again.").sectionNote()
                    }
                }

                Section {
                    Toggle("Hide names in reminders", isOn: $hideNames)
                    NavigationLink("Look back") { LookBackView() }
                } footer: {
                    Text("With names hidden, a reminder says how many people are on today's list and nothing else. So do the Lock Screen widgets.").sectionNote()
                }

                Section {
                    NavigationLink { SyncView() } label: {
                        LabeledContent("iCloud sync", value: Storage.syncing ? String(localized: "On") : String(localized: "Off"))
                    }
                    NavigationLink("Back up and export") { BackupView() }
                }

                Section {
                    LabeledContent("Country code") {
                        TextField("1", text: $countryCode).digitsEntry().multilineTextAlignment(.trailing)
                    }
                    #if os(macOS)
                    Toggle("Open at login", isOn: Binding(get: { openAtLogin }, set: setOpenAtLogin))
                    #endif
                } header: {
                    Text("WhatsApp").sectionNote()
                } footer: {
                    #if os(macOS)
                    Text(loginMessage ?? String(localized: "The country code is used for phone numbers saved without one. Open at login keeps the menu bar item available.")).sectionNote()
                    #else
                    Text("Used for phone numbers saved without a country code. Digits only: 1 for the US, 44 for the UK, 91 for India.").sectionNote()
                    #endif
                }

                Section {
                    NavigationLink("Privacy") { PrivacyView() }
                    NavigationLink("Help") { HelpView() }
                } footer: {
                    Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")").sectionNote()
                }
                }
                .listRowBackground(Ember.card)
                .tint(Ember.button)
            }
            .emberList()
            .navigationTitle("Settings")
            .toolbar {
                if let onDone {
                    ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) }
                }
            }
        }
    }

    #if os(macOS)
    private func setOpenAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginMessage = nil
        } catch {
            loginMessage = String(localized: "Couldn't change this: \(error.localizedDescription)")
        }
        openAtLogin = SMAppService.mainApp.status == .enabled
    }
    #endif

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(byAdding: .minute, value: reminderMinutes, to: Calendar.current.startOfDay(for: Date())) ?? Date()
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            reminderMinutes = (c.hour ?? 9) * 60 + (c.minute ?? 0)
        }
    }
}

/// The four groups and how often each comes up.
struct GroupsSettings: View {
    @Query private var people: [Person]
    @AppStorage(Keys.cadA) private var cadA = Cadences.standard.a
    @AppStorage(Keys.cadB) private var cadB = Cadences.standard.b
    @AppStorage(Keys.cadC) private var cadC = Cadences.standard.c
    @AppStorage(Keys.cadD) private var cadD = Cadences.standard.d

    var body: some View {
        Form {
            Section {
                row(.a, $cadA)
                row(.b, $cadB)
                row(.c, $cadC)
                row(.d, $cadD)
            } footer: {
                Text("Each person comes up this often after you were last in touch. A person can have their own pace: open them and choose Edit.").sectionNote()
            }
            .listRowBackground(Ember.card)
        }
        .emberList()
        .navigationTitle("Groups and how often")
        .inlineTitle()
    }

    private func row(_ tier: Tier, _ days: Binding<Int>) -> some View {
        let count = people.filter { $0.tier == tier }.count
        return Picker(selection: Binding(get: { days.wrappedValue }, set: { new in
            days.wrappedValue = new
            reschedule(tier)
        })) {
            ForEach(Pace.choices, id: \.self) { Text(Cadences.every(days: $0)).tag($0) }
            if !Pace.choices.contains(days.wrappedValue) { Text(Cadences.every(days: days.wrappedValue)).tag(days.wrappedValue) }
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(tier.label)
                Text(Wording.people(count)).font(.footnote).foregroundStyle(Ember.muted)
            }
        }
    }

    /// The group's pace changed, so everyone in it who follows the group gets a new next date.
    private func reschedule(_ tier: Tier) {
        let today = Day.today()
        for person in people where person.tier == tier && person.ownPace == 0 {
            person.changeGroup(to: tier, today: today)
        }
    }
}

/// Whether iCloud sync is working, in plain words. Found in Settings; never a pop-up.
struct SyncView: View {
    @Query private var people: [Person]
    @AppStorage(Keys.iCloudSync) private var iCloudSync = true
    @Environment(\.openURL) private var openURL
    @State private var account: CKAccountStatus = .couldNotDetermine

    private struct Status {
        var icon: String, title: String, text: String
        var showSettings = false
    }

    private var status: Status {
        if let failure = Storage.failure, iCloudSync {
            return Status(icon: "exclamationmark.icloud", title: String(localized: "Sync couldn't start"),
                          text: String(localized: "Your list is saved on this device, and nothing is lost. Details: \(failure)"))
        }
        if iCloudSync != Storage.syncing {
            return Status(icon: "arrow.clockwise.icloud", title: String(localized: "Reopen to finish"),
                          text: String(localized: "Close Been a While and open it again for this change to take effect."))
        }
        guard Storage.syncing else {
            return Status(icon: "icloud.slash", title: String(localized: "Sync is off"),
                          text: String(localized: "Your list is saved on this device only."))
        }
        if let error = SyncMonitor.shared.lastError {
            return Status(icon: "exclamationmark.icloud", title: String(localized: "The last sync didn't finish"),
                          text: String(localized: "Your list is saved on this device, and sync will try again by itself. Details: \(error)"))
        }
        switch account {
        case .available:
            return Status(icon: "checkmark.icloud", title: String(localized: "Up to date"),
                          text: String(localized: "Your people, notes and groups are kept in your own iCloud and appear on your other devices."))
        case .noAccount:
            return Status(icon: "icloud.slash", title: String(localized: "Sync is off"),
                          text: String(localized: "This device isn't signed in to iCloud. Your list is saved on this device, and nothing is lost."),
                          showSettings: true)
        case .restricted:
            return Status(icon: "icloud.slash", title: String(localized: "iCloud is restricted"),
                          text: String(localized: "iCloud isn't allowed on this device, so your list stays here."))
        case .temporarilyUnavailable:
            return Status(icon: "icloud", title: String(localized: "Waiting for iCloud"),
                          text: String(localized: "Changes are saved here and sent when iCloud is available again."))
        default:
            return Status(icon: "icloud", title: String(localized: "Checking iCloud"), text: "")
        }
    }

    var body: some View {
        let s = status
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: s.icon).font(.system(size: 22, weight: .medium)).foregroundStyle(Ember.accent)
                    .frame(width: 52, height: 52).background(Ember.quiet, in: Circle())
                    .padding(.bottom, 12)
                    .accessibilityHidden(true)
                Text(s.title).font(.title3.weight(.semibold)).foregroundStyle(Ember.text)
                if !s.text.isEmpty {
                    Text(s.text).font(.subheadline).foregroundStyle(Ember.secondary).padding(.top, 4)
                }
                if s.showSettings {
                    Button("Open Settings") { if let url = Platform.systemSettingsURL { openURL(url) } }
                        .buttonStyle(.quiet).padding(.top, 16)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 20)
            .padding(.horizontal, Ember.margin).padding(.top, 8)

            VStack(spacing: 0) {
                ValueRow(label: Platform.onThisDevice, value: Wording.people(people.count), chevron: false).padding(.vertical, 10)
                Divider().overlay(Ember.line)
                ValueRow(label: String(localized: "Last synced"), value: lastSynced, chevron: false).padding(.vertical, 10)
                Divider().overlay(Ember.line)
                Toggle("Sync with iCloud", isOn: $iCloudSync).tint(Ember.button).padding(.vertical, 6)
                    .foregroundStyle(Ember.text)
            }
            .rowsCard()
            .padding(.horizontal, Ember.margin).padding(.top, 10)

            Text("Until sync is on, Back up and export keeps a copy.")
                .font(.footnote).foregroundStyle(Ember.muted).multilineTextAlignment(.center)
                .padding(.horizontal, 30).padding(.top, 12)
        }
        .background(Ember.page)
        .navigationTitle("iCloud sync")
        .task { account = await Storage.accountStatus() }
    }

    private var lastSynced: String {
        guard let last = SyncMonitor.shared.lastSuccess else { return String(localized: "Never") }
        return last.formatted(date: .abbreviated, time: .shortened)
    }
}

/// A backup file is plain JSON, so it can be kept anywhere and read by other tools.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct BackupView: View {
    @Environment(\.modelContext) private var context
    @Query private var people: [Person]
    @State private var document: BackupDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var message: String?

    var body: some View {
        Form {
            Section {
                Button("Save a backup", systemImage: "square.and.arrow.up") {
                    document = (try? Backup.data(for: people)).map(BackupDocument.init)
                    exporting = document != nil
                }
                .disabled(people.isEmpty)
                Button("Restore from a backup", systemImage: "square.and.arrow.down") { importing = true }
            } footer: {
                Text(message ?? String(localized: "A backup is one file with your people, groups, dates and notes. Restoring adds the people who aren't here yet and leaves everyone else as they are.")).sectionNote()
            }
            .listRowBackground(Ember.card)
        }
        .emberList()
        .navigationTitle("Back up and export")
        .inlineTitle()
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "Been a While \(Day.today().iso)") { result in
            if case .success = result { message = String(localized: "Backup saved.") }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            message = restore(result)
        }
    }

    private func restore(_ result: Result<URL, Error>) -> String {
        guard case .success(let url) = result else { return String(localized: "Couldn't open that file.") }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let backup = try? WebBackup(data: data) else {
            return String(localized: "That file isn't a Been a While backup.")
        }
        let (added, skipped) = Backup.restore(backup, into: context, existing: people)
        if skipped == 0 { return String(localized: "Added \(Wording.people(added)).") }
        return String(localized: "Added \(Wording.people(added)). \(Wording.people(skipped)) already here, left as they are.")
    }
}

@MainActor
enum Backup {
    static func data(for people: [Person]) throws -> Data {
        let contacts = people.sorted { $0.name < $1.name }.map { p in
            WebBackup.Contact(
                name: p.name, tier: p.tier, email: p.email, phone: p.phone, city: p.city, tags: p.tags, notes: p.notes,
                lastContact: p.lastDay, nextContact: Day(p.nextContact), metOn: p.metOn.flatMap { Day($0) },
                log: p.history.compactMap { e in Day(e.date).map { WebBackup.Entry(date: $0, channel: e.channel, note: e.note) } },
                ownPace: p.ownPace, birthdayMonth: p.birthdayMonth, birthdayDay: p.birthdayDay, howMet: p.howMet)
        }
        return try WebBackup.encode(contacts: contacts, cadences: Keys.cadences())
    }

    /// Adds everyone in the backup who isn't here yet. Returns how many were added and skipped.
    static func restore(_ backup: WebBackup, into context: ModelContext, existing: [Person]) -> (added: Int, skipped: Int) {
        // On an empty app, take the backup's group paces too.
        if existing.isEmpty, let c = backup.cadences { Keys.set(c) }
        let today = Day.today(), cadences = Keys.cadences()
        var known = existing
        var added = 0
        for c in backup.contacts where known.firstMatching(email: c.email, name: c.name) == nil {
            let interval = cadences.days(for: c.tier, ownPace: c.ownPace)
            let next = c.nextContact ?? c.lastContact.map { Schedule.afterContact(on: $0, intervalDays: interval, today: today) } ?? today
            let person = Person(
                name: c.name, tier: c.tier, email: c.email, phone: c.phone, city: c.city, tags: c.tags, notes: c.notes,
                lastContact: c.lastContact, nextContact: next, metOn: c.metOn,
                birthdayMonth: c.birthdayMonth, birthdayDay: c.birthdayDay, howMet: c.howMet)
            person.ownPace = c.ownPace
            context.insert(person)
            for e in c.log {
                let entry = CheckIn(date: e.date, channel: e.channel, note: e.note)
                context.insert(entry)
                entry.person = person
            }
            known.append(person)
            added += 1
        }
        return (added, backup.contacts.count - added)
    }
}

/// The private monthly summary. Sharing it shows the numbers only.
struct LookBackView: View {
    @Query private var checkIns: [CheckIn]
    @State private var month = LookBackView.lastMonth()

    /// "YYYY-MM" for the month before this one.
    static func lastMonth() -> String {
        let date = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        return String(Day(date).iso.prefix(7))
    }

    var body: some View {
        let contacts = checkIns.compactMap { e -> (person: PersistentIdentifier, day: Day)? in
            guard let p = e.person, let d = Day(e.date) else { return nil }
            return (p.persistentModelID, d)
        }
        let summary = LookBack.summary(contacts: contacts, month: month)
        let thisMonth = String(Day.today().iso.prefix(7))
        let months = Set(contacts.map { String($0.day.iso.prefix(7)) }).filter { $0 != month && $0 <= thisMonth }.sorted(by: >)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Who you were in touch with").font(.body).foregroundStyle(Ember.secondary)
                    .padding(.horizontal, 6).padding(.bottom, 8)
                stat(summary.people, summary.people == 1 ? "person you were in touch with" : "people you were in touch with")
                stat(summary.afterLongGap, "back in touch after 6 months or more")
                if !months.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(months.prefix(12).enumerated()), id: \.element) { index, m in
                            if index > 0 { Divider().overlay(Ember.line) }
                            Button { month = m } label: {
                                ValueRow(label: Self.title(m), value: Wording.people(LookBack.summary(contacts: contacts, month: m).people))
                            }
                            .buttonStyle(.plain)
                            .padding(.vertical, 10)
                        }
                    }
                    .rowsCard()
                }
                Text("Sharing shows the numbers only. Names stay hidden.")
                    .font(.footnote).foregroundStyle(Ember.muted).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.top, 8)
            }
            .padding(.horizontal, Ember.margin)
        }
        .background(Ember.page)
        .navigationTitle(Self.title(month))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: shareText(summary)) { Image(systemName: "square.and.arrow.up") }
                    .accessibilityLabel("Share the numbers")
            }
        }
    }

    private func stat(_ n: Int, _ label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(n)").font(.system(.largeTitle, weight: .bold)).foregroundStyle(Ember.text)
            Text(label).font(.subheadline).foregroundStyle(Ember.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 18)
        .accessibilityElement(children: .combine)
    }

    private func shareText(_ s: LookBack.Summary) -> String {
        String(localized: "\(Self.title(month)): in touch with \(Wording.people(s.people)), \(s.afterLongGap) of them after 6 months or more. From Been a While.")
    }

    /// "November", or "November 2025" for another year.
    static func title(_ month: String) -> String {
        guard let day = Day(month + "-01") else { return month }
        let sameYear = month.prefix(4) == Day.today().iso.prefix(4)
        return day.date().formatted(sameYear ? .dateTime.month(.wide) : .dateTime.month(.wide).year())
    }
}

struct PrivacyView: View {
    var body: some View {
        InfoPage(title: "Privacy", items: [
            ("Your list is yours", "Everything you add stays on your devices and in your own iCloud. There is no account and no server run by us."),
            ("Nothing is collected", "The app has no analytics, no ads and no code from other companies."),
            ("Contacts stay in Contacts", "Your contacts are read on this device so you can choose people by name. Only the people you choose are saved, and your contacts are never changed."),
            ("Messages and calls are private", "Apple doesn't let apps see your messages or calls, so Been a While can't either. You tell it when you've been in touch."),
            ("Removing your data", "Removing a person deletes their notes and dates on all your devices. Deleting the app removes its data from this device."),
        ])
    }
}

struct HelpView: View {
    var body: some View {
        InfoPage(title: "Help", items: [
            ("What the ring shows", "The ring is full right after you've been in touch and empties as time passes. An empty ring with a dot means it's time. A dashed ring means no date is known yet."),
            ("How people reach Today", "Each group has a pace. When that much time has passed since you were last in touch, the person comes up. Only a few come up each day."),
            ("Later", "Swipe a person on Today, or use their menu, to see them again in a week. Undo appears for a few seconds."),
            ("Logging it yourself", "After a call or a visit, open the person and tap I got in touch. You can set the day and add a line to remember for next time."),
            ("Changing how often", "Settings, Groups and how often, changes a whole group. Edit on a person gives that one person their own pace."),
        ])
    }
}

/// A plain page of short headed paragraphs.
private struct InfoPage: View {
    let title: LocalizedStringKey
    let items: [(LocalizedStringKey, LocalizedStringKey)]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.0).font(.headline).foregroundStyle(Ember.text)
                        Text(item.1).font(.body).foregroundStyle(Ember.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
            }
            .padding(.horizontal, Ember.margin).padding(.vertical, 8)
        }
        .background(Ember.page)
        .navigationTitle(title)
    }
}
