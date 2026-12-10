import Contacts
import SwiftData
import SwiftUI
import KeepInTouchCore

enum ContactsAccess {
    /// Asks for Contacts access the first time, then reports where it stands.
    static func request() async -> CNAuthorizationStatus {
        if CNContactStore.authorizationStatus(for: .contacts) == .notDetermined {
            _ = try? await CNContactStore().requestAccess(for: .contacts)
        }
        return CNContactStore.authorizationStatus(for: .contacts)
    }
}

/// Someone in the address book, as the chooser shows them.
struct ContactEntry: Identifiable, Sendable {
    let id: String
    let name: String
    let phone: String, email: String, city: String
    let birthdayMonth: Int, birthdayDay: Int
    /// How strongly the card suggests someone close: a birthday, a photo or a nickname was added.
    let score: Int
    /// Why they're suggested, in words, from their own contact card.
    let reason: String?

    var initials: String {
        let formatter = PersonNameComponentsFormatter()
        formatter.style = .abbreviated
        let short = formatter.personNameComponents(from: name).map { formatter.string(from: $0) } ?? ""
        return short.isEmpty ? String(name.prefix(1)).uppercased() : short
    }

    static func load() async -> [ContactEntry] {
        await Task.detached(priority: .userInitiated) {
            let keys: [CNKeyDescriptor] = [
                CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
                CNContactOrganizationNameKey as CNKeyDescriptor,
                CNContactEmailAddressesKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactPostalAddressesKey as CNKeyDescriptor,
                CNContactBirthdayKey as CNKeyDescriptor,
                CNContactNicknameKey as CNKeyDescriptor,
                CNContactImageDataAvailableKey as CNKeyDescriptor,
            ]
            var out: [ContactEntry] = []
            let months = Calendar.current.monthSymbols
            try? CNContactStore().enumerateContacts(with: CNContactFetchRequest(keysToFetch: keys)) { c, _ in
                let email = c.emailAddresses.first.map { $0.value as String } ?? ""
                let phone = c.phoneNumbers.first?.value.stringValue ?? ""
                let name = CNContactFormatter.string(from: c, style: .fullName)
                    ?? [c.organizationName, email, phone].first { !$0.isEmpty } ?? ""
                guard !name.isEmpty else { return }
                let month = c.birthday?.month ?? 0, day = c.birthday?.day ?? 0
                let hasBirthday = (1...12).contains(month) && day > 0
                var reason: String?
                if hasBirthday { reason = String(localized: "Birthday in \(months[month - 1])") }
                else if c.imageDataAvailable { reason = String(localized: "Has a photo in Contacts") }
                else if !c.nickname.isEmpty { reason = String(localized: "Has a nickname in Contacts") }
                let score = (hasBirthday ? 2 : 0) + (c.imageDataAvailable ? 1 : 0) + (c.nickname.isEmpty ? 0 : 1)
                out.append(ContactEntry(id: c.identifier, name: name, phone: phone, email: email,
                                        city: c.postalAddresses.first?.value.city ?? "",
                                        birthdayMonth: hasBirthday ? month : 0, birthdayDay: hasBirthday ? day : 0,
                                        score: score, reason: reason))
            }
            return out.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value
    }
}

/// Adds chosen people. Used by the chooser and by the form for adding by hand.
@MainActor
enum Adding {
    /// New people have no date yet, so the first two go on today's list and the rest arrive a few
    /// a day, family first. People already in Been a While are left as they are.
    static func add(_ chosen: [ContactEntry], group: (ContactEntry) -> Tier, existing: [Person], context: ModelContext) {
        let fresh = chosen.filter { existing.firstMatching(email: $0.email, name: $0.name, contactIdentifier: $0.id) == nil }
            .sorted { (group($0).rawValue, $0.name) < (group($1).rawValue, $1.name) }
        let today = Day.today()
        let days = Schedule.arrivals(count: fresh.count, today: today, perDay: Keys.perDay())
        for (entry, day) in zip(fresh, days) {
            context.insert(Person(name: entry.name, tier: group(entry), email: entry.email, phone: entry.phone,
                                  city: entry.city, nextContact: day, contactIdentifier: entry.id,
                                  birthdayMonth: entry.birthdayMonth, birthdayDay: entry.birthdayDay))
        }
    }
}

/// The first screen of a new install: what the app does, and one button.
struct WelcomeView: View {
    @State private var adding = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                AppGlyph(size: 104)
                    .padding(.top, 70).padding(.bottom, 26)
                Text("Been a While").font(.largeTitle.bold()).foregroundStyle(Ember.text)
                Text("Stay close, a few people at a time.")
                    .font(.title3).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
                    .padding(.top, 6).padding(.horizontal, 40)
                VStack(alignment: .leading, spacing: 18) {
                    step(1, "Choose the people you want to stay close to")
                    step(2, "Get a short list each day")
                    step(3, "Start a message or call in one tap")
                }
                .padding(.top, 40).padding(.horizontal, 34)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Ember.page)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 14) {
                Button("Choose your people") { adding = true }.buttonStyle(.main)
                Text("No sign-up. Your list stays on your devices and in your own iCloud.")
                    .font(.footnote).foregroundStyle(Ember.muted).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 10)
            .background(Ember.page)
        }
        .sheet(isPresented: $adding) { AddFlow(start: .explainer) }
    }

    private func step(_ n: Int, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Text("\(n)").font(.subheadline.weight(.semibold)).foregroundStyle(Ember.secondary)
                .frame(width: 30, height: 30).background(Ember.quiet, in: Circle())
                .accessibilityHidden(true)
            Text(text).font(.body).foregroundStyle(Ember.text)
        }
    }
}

/// The app's mark: an almost closed ring on coral. A sketch until the final icon is drawn.
struct AppGlyph: View {
    var size: CGFloat = 104

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(LinearGradient(colors: [Color(red: 1, green: 0.61, blue: 0.37), Color(red: 0.89, green: 0.28, blue: 0.10)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay {
                Circle().trim(from: 0, to: 0.78)
                    .stroke(Color(red: 1, green: 0.96, blue: 0.93), style: StrokeStyle(lineWidth: size * 0.08, lineCap: .round))
                    .rotationEffect(.degrees(-60))
                    .padding(size * 0.25)
            }
            .accessibilityHidden(true)
    }
}

/// Adding people: an optional explainer, the chooser, and the form for adding by hand.
struct AddFlow: View {
    enum Start: Hashable { case explainer, chooser, byHand }
    let start: Start
    @Environment(\.dismiss) private var dismiss
    @State private var path: [Start] = []

    var body: some View {
        NavigationStack(path: $path) {
            screen(start)
                .navigationDestination(for: Start.self) { screen($0) }
        }
        .tint(Ember.accent)
        .sheetSize()
    }

    @ViewBuilder
    private func screen(_ step: Start) -> some View {
        switch step {
        case .explainer:
            ContactsExplainer(onContinue: { path.append(.chooser) }, onByHand: { path.append(.byHand) }, onClose: { dismiss() })
        case .chooser:
            ContactChooser(isRoot: start == .chooser, onByHand: { path.append(.byHand) }, onDone: { dismiss() })
        case .byHand:
            AddByHandForm(isRoot: start == .byHand, onDone: { dismiss() })
        }
    }
}

/// Before Apple's permission question: why the app asks, and a way to go on without it.
struct ContactsExplainer: View {
    var onContinue: () -> Void
    var onByHand: () -> Void
    var onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Image(systemName: "person.2")
                    .font(.system(size: 38, weight: .medium)).foregroundStyle(Ember.accent)
                    .frame(width: 92, height: 92).background(Ember.quiet, in: Circle())
                    .padding(.top, 60).padding(.bottom, 26)
                    .accessibilityHidden(true)
                Text("Choose from your contacts").font(.title.bold()).foregroundStyle(Ember.text)
                    .multilineTextAlignment(.center)
                Text("Been a While asks to see your contacts so you can choose people by name. You can share all of them or only some. Nothing is uploaded.")
                    .font(.body).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
                    .padding(.top, 12)
            }
            .padding(.horizontal, 34)
        }
        .background(Ember.page)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button("Continue", action: onContinue).buttonStyle(.main)
                Button("Add people by hand", action: onByHand).buttonStyle(.quiet)
                Text("Apple's permission question comes next.")
                    .font(.footnote).foregroundStyle(Ember.muted).padding(.top, 4)
            }
            .padding(.horizontal, 20).padding(.vertical, 10)
            .background(Ember.page)
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark", action: onClose) }
        }
    }
}

/// Search your contacts, tick the people you want, then choose a group.
struct ContactChooser: View {
    var isRoot: Bool
    var onByHand: () -> Void
    var onDone: () -> Void

    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @Query private var people: [Person]
    @State private var access: CNAuthorizationStatus = .notDetermined
    @State private var entries: [ContactEntry] = []
    @State private var selected: Set<String> = []
    @State private var query = ""
    @State private var loading = true
    @State private var choosingGroup = false

    private var isLimited: Bool {
        #if os(iOS)
        access == .limited
        #else
        false
        #endif
    }

    /// Best matches first: a name that starts with what you typed, then a word that does, then anywhere.
    private func results(_ q: String) -> [ContactEntry] {
        func rank(_ e: ContactEntry) -> Int? {
            let name = e.name.lowercased()
            if name.hasPrefix(q) { return 0 }
            if name.split(separator: " ").contains(where: { $0.hasPrefix(q) }) { return 1 }
            if name.contains(q) { return 2 }
            return nil
        }
        return entries.compactMap { e in rank(e).map { ($0, e) } }
            .sorted { ($0.0, $0.1.name.lowercased()) < ($1.0, $1.1.name.lowercased()) }.map(\.1)
    }

    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let found = q.isEmpty ? [] : results(q)
        let suggested = Array(entries.filter { $0.score > 0 && !isAdded($0) }
            .sorted { ($1.score, $0.name) < ($0.score, $1.name) }.prefix(12))
        Group {
            if loading {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if access == .denied || access == .restricted {
                noAccess
            } else {
                List {
                    if isLimited {
                        Button { openSettings() } label: {
                            ValueRow(label: String(localized: "Showing only the contacts you shared"), value: String(localized: "Share more"))
                        }
                        .listRowBackground(Ember.card)
                    }
                    if !q.isEmpty {
                        Section(found.count == 1 ? "1 contact" : "\(found.count) contacts") {
                            ForEach(found) { row($0, showReason: false) }
                        }
                    } else {
                        if !suggested.isEmpty {
                            Section(heading: "Suggested from your contacts") { ForEach(suggested) { row($0, showReason: true) } }
                        }
                        Section(heading: "All contacts") { ForEach(entries) { row($0, showReason: false) } }
                    }
                    Section {
                        Button(action: onByHand) { ValueRow(label: String(localized: "Add someone by hand")) }
                            .listRowBackground(Ember.card)
                    }
                }
                .emberList()
                .overlay {
                    if !q.isEmpty && found.isEmpty {
                        VStack(spacing: 8) {
                            Text("No contacts match").font(.title2.bold()).foregroundStyle(Ember.text)
                            Text("Check the spelling, or add this person by hand.")
                                .font(.body).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
                            Button("Add by hand", action: onByHand)
                                .buttonStyle(.quiet).fixedSize().padding(.top, 8)
                        }
                        .padding(.horizontal, 40)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Ember.page)
                    }
                }
                .scrollDismissesKeyboard(.immediately)
                // The app's own field, so search is always in view at the top, above the list.
                .safeAreaInset(edge: .top) {
                    SearchField(prompt: "Search your contacts", text: $query)
                        .padding(.horizontal, Ember.margin).padding(.top, 4).padding(.bottom, 8)
                        .background(Ember.page)
                }
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 8) {
                        Button("Continue") { choosingGroup = true }
                            .buttonStyle(.main)
                            .disabled(selected.isEmpty).opacity(selected.isEmpty ? 0.45 : 1)
                        Text(selected.isEmpty ? String(localized: "Tick the people you want to stay close to")
                             : selected.count == 1 ? String(localized: "1 person chosen")
                             : String(localized: "\(selected.count) people chosen"))
                            .font(.footnote).foregroundStyle(Ember.muted)
                    }
                    .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
                    .background(Ember.page)
                }
            }
        }
        .background(Ember.page)
        .navigationTitle("Choose people")
        .inlineTitle()
        .toolbar {
            if isRoot {
                ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } }
            }
        }
        .task {
            access = await ContactsAccess.request()
            if access == .authorized || isLimited { entries = await ContactEntry.load() }
            loading = false
        }
        .sheet(isPresented: $choosingGroup) {
            GroupSheet(chosen: entries.filter { selected.contains($0.id) }) {
                onDone()
            }
        }
    }

    private func isAdded(_ entry: ContactEntry) -> Bool {
        people.firstMatching(email: entry.email, name: entry.name, contactIdentifier: entry.id) != nil
    }

    private func row(_ entry: ContactEntry, showReason: Bool) -> some View {
        let added = isAdded(entry), isOn = selected.contains(entry.id)
        return Button {
            if isOn { selected.remove(entry.id) } else { selected.insert(entry.id) }
        } label: {
            HStack(spacing: 12) {
                Text(entry.initials).font(.subheadline.weight(.semibold)).foregroundStyle(Ember.secondary)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: 40, height: 40).background(Ember.quiet, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.name).font(.headline).foregroundStyle(added ? Ember.secondary : Ember.text)
                    if added {
                        Text("Already in Been a While").font(.footnote).foregroundStyle(Ember.muted)
                    } else if isOn && !showReason {
                        Text("Chosen").font(.footnote).foregroundStyle(Ember.muted)
                    } else if showReason, let reason = entry.reason {
                        Text(reason).font(.footnote).foregroundStyle(Ember.muted)
                    }
                }
                Spacer(minLength: 8)
                if added {
                    Image(systemName: "checkmark").font(.body.weight(.semibold)).foregroundStyle(Ember.edge)
                } else {
                    Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 26)).foregroundStyle(isOn ? Ember.button : Ember.edge)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(added)
        .listRowBackground(Ember.card)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var noAccess: some View {
        ScrollView {
            VStack(spacing: 0) {
                Image(systemName: "person.2")
                    .font(.system(size: 38, weight: .medium)).foregroundStyle(Ember.accent)
                    .frame(width: 92, height: 92).background(Ember.quiet, in: Circle())
                    .padding(.top, 80).padding(.bottom, 26)
                    .accessibilityHidden(true)
                Text("Been a While can't see your contacts").font(.title2.bold()).foregroundStyle(Ember.text)
                    .multilineTextAlignment(.center)
                Text("You can allow it in Settings, or add people by hand. Either way works.")
                    .font(.body).foregroundStyle(Ember.secondary).multilineTextAlignment(.center)
                    .padding(.top, 12)
            }
            .padding(.horizontal, 34)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Button("Open Settings") { openSettings() }.buttonStyle(.main)
                Button("Add people by hand", action: onByHand).buttonStyle(.quiet)
            }
            .padding(.horizontal, 20).padding(.vertical, 10)
            .background(Ember.page)
        }
    }

    private func openSettings() {
        if let url = Platform.contactsSettingsURL { openURL(url) }
    }
}

/// After Continue: one group for everyone chosen, or a group for each person.
struct GroupSheet: View {
    let chosen: [ContactEntry]
    var onAdded: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.cadences) private var cadences
    @Query private var people: [Person]
    @State private var group = Tier.b
    @State private var own: [String: Tier] = [:]
    @State private var perPerson = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    if perPerson {
                        circleButton("chevron.left", label: "Back") { perPerson = false }
                    }
                    Spacer()
                    circleButton("xmark", label: "Close") { dismiss() }
                }
                .padding(.top, 14)
                Text(perPerson ? "A group for each person" : "Choose a group")
                    .font(.title2.bold()).foregroundStyle(Ember.text).padding(.top, 6)
                Text(perPerson ? "Tap a group to change it. The group sets how often each person comes up."
                     : chosen.count == 1 ? "The group sets how often this person comes up. You can change it any time."
                     : "For the \(chosen.count) people you chose. The group sets how often each person comes up. You can change it any time.")
                    .font(.subheadline).foregroundStyle(Ember.secondary)
                    .padding(.top, 4).padding(.bottom, 16)

                if perPerson { each } else { batch }
            }
            .padding(.horizontal, 20)
        }
        .safeAreaInset(edge: .bottom) {
            Button(chosen.count == 1 ? "Add 1 person" : "Add \(chosen.count) people") {
                Adding.add(chosen, group: { perPerson ? (own[$0.id] ?? group) : group }, existing: people, context: context)
                dismiss()
                onAdded()
            }
            .buttonStyle(.main)
            .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
            .background(Ember.page)
        }
        .background(Ember.page)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Ember.page)
        .sheetSize()
    }

    private var batch: some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                ForEach(Tier.allCases) { tier in
                    if tier != .a { Divider().overlay(Ember.line) }
                    Button { group = tier } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(tier.label).font(.headline).foregroundStyle(Ember.text)
                                Text(cadences.title(for: tier)).font(.subheadline).foregroundStyle(Ember.secondary)
                            }
                            Spacer()
                            if tier == group {
                                Image(systemName: "checkmark").font(.body.weight(.bold)).foregroundStyle(Ember.accent)
                            }
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tier == group ? .isSelected : [])
                }
            }
            .rowsCard()

            if chosen.count > 1 {
                Button { perPerson = true } label: { ValueRow(label: String(localized: "Choose for each person")) }
                    .buttonStyle(.plain)
                    .card(padding: 14)
            }
        }
    }

    private var each: some View {
        VStack(spacing: 0) {
            ForEach(Array(chosen.enumerated()), id: \.element.id) { index, entry in
                if index > 0 { Divider().overlay(Ember.line) }
                let tier = own[entry.id] ?? group
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.name).font(.headline).foregroundStyle(Ember.text)
                        Text(cadences.title(for: tier)).font(.footnote).foregroundStyle(Ember.muted)
                    }
                    Spacer(minLength: 8)
                    Picker(entry.name, selection: Binding(get: { tier }, set: { own[entry.id] = $0 })) {
                        ForEach(Tier.allCases) { Text($0.label).tag($0) }
                    }
                    .labelsHidden()
                    .tint(Ember.text)
                }
                .padding(.vertical, 8)
            }
        }
        .rowsCard()
    }

    private func circleButton(_ icon: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(Ember.text)
                .frame(width: 44, height: 44).background(Ember.card, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Add someone who isn't in Contacts, or when Contacts isn't shared. A name is enough.
struct AddByHandForm: View {
    var isRoot: Bool
    var onDone: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.cadences) private var cadences
    @State private var name = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var group = Tier.b
    @State private var knowsLast = false
    @State private var last = Date()

    var body: some View {
        Form {
            Section(heading: "Who") {
                TextField("Name", text: $name).textContentType(.name)
                TextField("Phone (optional)", text: $phone).phoneEntry()
                TextField("Email (optional)", text: $email).emailEntry()
            }
            .listRowBackground(Ember.card)
            Section(heading: "How often") {
                Picker("Group", selection: $group) {
                    ForEach(Tier.allCases) { Text($0.label).tag($0) }
                }
                LabeledContent("Comes up", value: cadences.title(for: group))
            }
            .listRowBackground(Ember.card)
            Section {
                Toggle("I know when we were last in touch", isOn: $knowsLast)
                if knowsLast {
                    DatePicker("Date", selection: $last, in: ...Date(), displayedComponents: .date)
                }
            } header: {
                Text("Last in touch").sectionNote()
            } footer: {
                Text("Saved in Been a While only. Your contacts aren't changed.").sectionNote()
            }
            .listRowBackground(Ember.card)
        }
        .emberList()
        .navigationTitle("New person")
        .inlineTitle()
        .toolbar {
            if isRoot {
                ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Add person") { save(); onDone() }
                .buttonStyle(.main)
                .disabled(trimmed.isEmpty).opacity(trimmed.isEmpty ? 0.45 : 1)
                .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 8)
                .background(Ember.page)
        }
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    private func save() {
        let today = Day.today()
        let lastDay = knowsLast ? Day(last) : nil
        let interval = cadences.days(for: group)
        let next = lastDay.map { Schedule.afterContact(on: $0, intervalDays: interval, today: today) } ?? today
        context.insert(Person(name: trimmed, tier: group, email: email.trimmingCharacters(in: .whitespaces),
                              phone: phone.trimmingCharacters(in: .whitespaces), lastContact: lastDay, nextContact: next))
    }
}

/// The "+" on the People tab.
struct AddButton: View {
    @State private var flow: AddFlow.Start?

    var body: some View {
        Menu {
            Button("From your contacts", systemImage: "person.crop.circle.badge.plus") { flow = .chooser }
            Button("By hand", systemImage: "square.and.pencil") { flow = .byHand }
        } label: {
            Image(systemName: "plus")
        }
        .accessibilityLabel("Add people")
        .sheet(item: $flow) { AddFlow(start: $0) }
    }
}

extension AddFlow.Start: Identifiable {
    var id: Self { self }
}
