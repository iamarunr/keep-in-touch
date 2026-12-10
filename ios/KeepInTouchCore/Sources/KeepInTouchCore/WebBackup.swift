import Foundation

/// A backup file from the web app: `{app, format: 1, exportedAt, settings, contacts}`.
/// A bare array of contacts, or `{contacts: [...]}`, is accepted too, as the web app's Restore does.
public struct WebBackup: Sendable {
    public struct Entry: Sendable, Equatable {
        public var date: Day
        public var channel: String
        public var note: String

        public init(date: Day, channel: String, note: String = "") {
            self.date = date; self.channel = channel; self.note = note
        }
    }

    public struct Contact: Sendable {
        public var name: String
        public var tier: Tier
        public var email: String
        public var phone: String
        public var city: String
        public var tags: [String]
        public var notes: String
        public var lastContact: Day?
        public var nextContact: Day?
        public var metOn: Day?
        public var log: [Entry]
        // Added by the iOS app. Older backups don't have them.
        public var ownPace = 0
        public var birthdayMonth = 0
        public var birthdayDay = 0
        public var howMet = ""

        public init(name: String, tier: Tier, email: String = "", phone: String = "", city: String = "",
                    tags: [String] = [], notes: String = "", lastContact: Day? = nil, nextContact: Day? = nil,
                    metOn: Day? = nil, log: [Entry] = [], ownPace: Int = 0, birthdayMonth: Int = 0,
                    birthdayDay: Int = 0, howMet: String = "") {
            self.name = name; self.tier = tier; self.email = email; self.phone = phone; self.city = city
            self.tags = tags; self.notes = notes; self.lastContact = lastContact; self.nextContact = nextContact
            self.metOn = metOn; self.log = log; self.ownPace = ownPace; self.birthdayMonth = birthdayMonth
            self.birthdayDay = birthdayDay; self.howMet = howMet
        }
    }

    public var contacts: [Contact]
    public var cadences: Cadences?
    public var goal: Int?

    public enum ReadError: Error { case notABackup }

    public init(data: Data) throws {
        let json = try JSONSerialization.jsonObject(with: data)
        let root = json as? [String: Any]
        guard let rows = (json as? [Any]) ?? (root?["contacts"] as? [Any]) else { throw ReadError.notABackup }

        func str(_ v: Any?) -> String { (v as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
        func day(_ v: Any?) -> Day? { (v as? String).flatMap { Day($0) } }

        contacts = rows.compactMap { row in
            guard let r = row as? [String: Any] else { return nil }
            let name = str(r["name"])
            guard !name.isEmpty else { return nil }
            let log: [Entry] = (r["log"] as? [Any] ?? []).compactMap { e in
                guard let e = e as? [String: Any], let d = day(e["date"]) else { return nil }
                return Entry(date: d, channel: str(e["channel"]), note: str(e["note"]))
            }
            return Contact(
                name: name, tier: Tier(rawValue: str(r["tier"])) ?? .c,
                email: str(r["email"]), phone: str(r["phone"]), city: str(r["city"]),
                tags: (r["tags"] as? [Any] ?? []).map { str($0) }.filter { !$0.isEmpty },
                notes: str(r["notes"]),
                lastContact: day(r["lastContact"]), nextContact: day(r["nextContact"]), metOn: day(r["metOn"]),
                log: log,
                ownPace: (r["ownPace"] as? NSNumber)?.intValue ?? 0,
                birthdayMonth: (r["birthdayMonth"] as? NSNumber)?.intValue ?? 0,
                birthdayDay: (r["birthdayDay"] as? NSNumber)?.intValue ?? 0,
                howMet: str(r["howMet"]))
        }

        let settings = root?["settings"] as? [String: Any]
        if let cad = settings?["cad"] as? [String: Any] {
            func n(_ k: String, _ fallback: Int) -> Int { (cad[k] as? NSNumber)?.intValue ?? Int(str(cad[k])) ?? fallback }
            let s = Cadences.standard
            cadences = Cadences(a: n("A", s.a), b: n("B", s.b), c: n("C", s.c), d: n("D", s.d))
        }
        goal = (settings?["goal"] as? NSNumber)?.intValue
    }

    /// Writes a backup in the same format, so it can be read back by `init(data:)`.
    public static func encode(contacts: [Contact], cadences: Cadences, exportedAt: Date = Date()) throws -> Data {
        func entry(_ e: Entry) -> [String: Any] { ["date": e.date.iso, "channel": e.channel, "note": e.note] }
        let rows: [[String: Any]] = contacts.map { c in
            var row: [String: Any] = [
                "name": c.name, "tier": c.tier.rawValue, "email": c.email, "phone": c.phone, "city": c.city,
                "tags": c.tags, "notes": c.notes, "log": c.log.map(entry),
                "ownPace": c.ownPace, "birthdayMonth": c.birthdayMonth, "birthdayDay": c.birthdayDay, "howMet": c.howMet,
            ]
            row["lastContact"] = c.lastContact?.iso ?? NSNull()
            row["nextContact"] = c.nextContact?.iso ?? NSNull()
            row["metOn"] = c.metOn?.iso ?? NSNull()
            return row
        }
        let root: [String: Any] = [
            "app": "been-a-while", "format": 1,
            "exportedAt": ISO8601DateFormatter().string(from: exportedAt),
            "settings": ["cad": ["A": cadences.a, "B": cadences.b, "C": cadences.c, "D": cadences.d]],
            "contacts": rows,
        ]
        return try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
    }
}
