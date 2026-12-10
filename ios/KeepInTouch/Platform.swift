import Contacts
import SwiftUI
#if os(macOS)
import AppKit
#else
import ContactsUI
import UIKit
#endif

// The few places where iPhone and Mac need different code, so the screens themselves don't.
// The differences the widgets need too (colours, where the data is kept) are in
// `Common/PlatformCommon.swift`.

extension Color {
    static var pageBackground: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemGroupedBackground)
        #endif
    }

    static var cardBackground: Color {
        #if os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #else
        Color(uiColor: .secondarySystemGroupedBackground)
        #endif
    }
}

extension ToolbarItemPlacement {
    static var leading: ToolbarItemPlacement {
        #if os(macOS)
        .automatic
        #else
        .topBarLeading
        #endif
    }
}

extension View {
    @ViewBuilder func inlineTitle() -> some View {
        #if os(macOS)
        self
        #else
        navigationBarTitleDisplayMode(.inline)
        #endif
    }

    /// Less space between the sections of a list, where the platform has that choice.
    @ViewBuilder func compactSections() -> some View {
        #if os(macOS)
        self
        #else
        listSectionSpacing(.compact)
        #endif
    }

    @ViewBuilder func emailEntry() -> some View {
        #if os(macOS)
        autocorrectionDisabled()
        #else
        keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
        #endif
    }

    @ViewBuilder func phoneEntry() -> some View {
        #if os(macOS)
        self
        #else
        keyboardType(.phonePad)
        #endif
    }

    @ViewBuilder func digitsEntry() -> some View {
        #if os(macOS)
        self
        #else
        keyboardType(.numberPad)
        #endif
    }

    @ViewBuilder func noCapitals() -> some View {
        #if os(macOS)
        self
        #else
        textInputAutocapitalization(.never)
        #endif
    }

    /// Mac sheets and forms size to their content, so they need a minimum and the grouped look.
    @ViewBuilder func sheetSize() -> some View {
        #if os(macOS)
        formStyle(.grouped).frame(minWidth: 440, minHeight: 480)
        #else
        self
        #endif
    }

    /// A search field that is always in view above a list: under the title on iPhone and iPad,
    /// in the toolbar on Mac.
    @ViewBuilder func searchAlwaysInView(text: Binding<String>, prompt: Text) -> some View {
        #if os(macOS)
        searchable(text: text, prompt: prompt)
        #else
        searchable(text: text, placement: .navigationBarDrawer(displayMode: .always), prompt: prompt)
        #endif
    }
}

/// "Settings" in the sidebar: its own window on Mac, a sheet on iPad.
struct OpenSettingsButton: View {
    /// What to do on iPad.
    var onPad: () -> Void
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif

    var body: some View {
        Button {
            #if os(macOS)
            openSettings()
            #else
            onPad()
            #endif
        } label: {
            Label("Settings", systemImage: "slider.horizontal.3")
        }
    }
}

extension View {
    /// Shows a person's card from Contacts: in a sheet on iPhone and iPad, in the Contacts app on Mac.
    @ViewBuilder func contactCard(isPresented: Binding<Bool>, identifier: String?) -> some View {
        #if os(macOS)
        onChange(of: isPresented.wrappedValue) { _, show in
            guard show else { return }
            isPresented.wrappedValue = false
            if let identifier, let url = URL(string: "addressbook://\(identifier)") { NSWorkspace.shared.open(url) }
        }
        #else
        sheet(isPresented: isPresented) {
            if let identifier { ContactCardSheet(identifier: identifier) }
        }
        #endif
    }
}

#if os(iOS)
/// Apple's own contact card, so details are changed in Contacts and nowhere else.
private struct ContactCardSheet: View {
    let identifier: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let contact = try? CNContactStore().unifiedContact(
            withIdentifier: identifier, keysToFetch: [CNContactViewController.descriptorForRequiredKeys()])
        if let contact {
            ContactCard(contact: contact) { dismiss() }.ignoresSafeArea()
        } else {
            ContentUnavailableView("Not in Contacts on this device", systemImage: "person.crop.circle.badge.questionmark",
                                   description: Text("This person was chosen on another device, or Been a While can't see your contacts here."))
        }
    }
}

private struct ContactCard: UIViewControllerRepresentable {
    let contact: CNContact
    let onDone: () -> Void

    func makeUIViewController(context: Context) -> UINavigationController {
        let card = CNContactViewController(for: contact)
        card.contactStore = CNContactStore()
        card.navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { _ in onDone() })
        return UINavigationController(rootViewController: card)
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {}
}
#endif

enum Platform {
    /// Where the person signs in to iCloud. On iPhone and iPad this opens the app's page in Settings,
    /// which is as close as an app is allowed to link.
    static var systemSettingsURL: URL? {
        #if os(macOS)
        URL(string: "x-apple.systempreferences:com.apple.preferences.AppleIDPrefPane")
        #else
        URL(string: UIApplication.openSettingsURLString)
        #endif
    }

    /// "On this iPhone", "On this iPad", "On this Mac".
    static var onThisDevice: String {
        #if os(macOS)
        String(localized: "On this Mac")
        #else
        UIDevice.current.userInterfaceIdiom == .pad ? String(localized: "On this iPad") : String(localized: "On this iPhone")
        #endif
    }

    /// Where the person turns Contacts access on for this app.
    static var contactsSettingsURL: URL? {
        #if os(macOS)
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Contacts")
        #else
        URL(string: UIApplication.openSettingsURLString)
        #endif
    }
}
