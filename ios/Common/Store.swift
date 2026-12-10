import CoreData
import Foundation
import SwiftData

/// Where people and check-ins are kept: on this device only, or on this device and in the
/// person's own iCloud account (their private CloudKit database), which syncs their devices.
///
/// On iPhone and iPad the file lives in the place the app shares with its widgets, so a widget
/// can show today's list and mark someone as done. The widgets never sync and never create the
/// file; only the app does.
enum Storage {
    /// Whether this launch opened the store with iCloud sync. Fixed until the app restarts.
    private(set) static var syncing = false

    /// Why the synced store couldn't be opened at launch, if it couldn't.
    private(set) static var failure: String?

    /// The one container of this process. In the widgets it is nil until the app has been set up,
    /// so they look again each time they're asked.
    @MainActor
    static var shared: ModelContainer? {
        guard SharedPlace.inWidgets else { return app }
        if forWidgets == nil { forWidgets = openForWidgets() }
        return forWidgets
    }

    /// The app's container. Opening the data store is the one thing the app can't run without.
    static let app: ModelContainer = openForApp()

    @MainActor private static var forWidgets: ModelContainer?

    private static let schema = Schema([Person.self, CheckIn.self])
    private static let fileName = "default.store"

    /// Where the file was before there were widgets, and still is on Mac.
    private static var insideApp: URL { URL.applicationSupportDirectory.appending(path: fileName) }

    private static var besideWidgets: URL? {
        SharedPlace.folder?.appending(path: "Library/Application Support", directoryHint: .isDirectory).appending(path: fileName)
    }

    private static func openForApp() -> ModelContainer {
        let url = appStoreURL()
        func configuration(sync: Bool) -> ModelConfiguration {
            let cloud: ModelConfiguration.CloudKitDatabase = sync ? .automatic : .none
            if let url { return ModelConfiguration(schema: schema, url: url, cloudKitDatabase: cloud) }
            return ModelConfiguration(schema: schema, cloudKitDatabase: cloud)
        }
        let wanted = UserDefaults.standard.object(forKey: Keys.iCloudSync) as? Bool ?? true
        if wanted {
            do {
                let synced = try ModelContainer(for: schema, configurations: configuration(sync: true))
                syncing = true
                return synced
            } catch {
                failure = String(describing: error)
                print("iCloud store failed to open: \(error)")
            }
        }
        // The same store file either way, so turning sync off or on never loses what's on the device.
        do {
            return try ModelContainer(for: schema, configurations: configuration(sync: false))
        } catch {
            fatalError("Couldn't open the data store: \(error)")
        }
    }

    private static func openForWidgets() -> ModelContainer? {
        guard let url = besideWidgets, FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
    }

    /// The file the app opens. `nil` means SwiftData's own choice, which is what the Mac has always used.
    private static func appStoreURL() -> URL? {
        #if os(macOS)
        return nil
        #else
        let files = FileManager.default
        guard let shared = besideWidgets else {
            // No shared place in this build, so the widgets stay empty and the app works as before.
            try? files.createDirectory(at: insideApp.deletingLastPathComponent(), withIntermediateDirectories: true)
            return insideApp
        }
        if files.fileExists(atPath: shared.path) { return shared }
        try? files.createDirectory(at: shared.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard files.fileExists(atPath: insideApp.path) else { return shared }

        // A version from before the widgets kept the file inside the app. Copy it across once,
        // with the database's own copying so nothing half-written is left behind. The original
        // stays where it is, untouched.
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: NSManagedObjectModel())
        do {
            try coordinator.replacePersistentStore(at: shared, destinationOptions: nil,
                                                   withPersistentStoreFrom: insideApp, sourceOptions: nil, type: .sqlite)
            print("Data store moved beside the widgets")
            return shared
        } catch {
            print("Couldn't move the data store, staying with the old place: \(error)")
            try? coordinator.destroyPersistentStore(at: shared, type: .sqlite, options: nil)
            for suffix in ["", "-wal", "-shm"] { try? files.removeItem(atPath: shared.path + suffix) }
            return insideApp
        }
        #endif
    }
}

// A person or a check-in, named in a way that survives a trip through a widget, a link or Siri.
extension PersistentModel {
    var key: String {
        (try? JSONEncoder().encode(persistentModelID))?.base64EncodedString() ?? ""
    }
}

extension ModelContext {
    private func identifier(_ key: String) -> PersistentIdentifier? {
        Data(base64Encoded: key).flatMap { try? JSONDecoder().decode(PersistentIdentifier.self, from: $0) }
    }

    func person(key: String) -> Person? {
        guard let id = identifier(key) else { return nil }
        var descriptor = FetchDescriptor<Person>(predicate: #Predicate { $0.persistentModelID == id })
        descriptor.fetchLimit = 1
        return try? fetch(descriptor).first
    }

    func checkIn(key: String) -> CheckIn? {
        guard let id = identifier(key) else { return nil }
        var descriptor = FetchDescriptor<CheckIn>(predicate: #Predicate { $0.persistentModelID == id })
        descriptor.fetchLimit = 1
        return try? fetch(descriptor).first
    }
}
