import Foundation

/// The four groups. A person's group decides how often they come up, unless they have their own pace.
/// The stored values are still "A" to "D", from Derek Sivers' four lists, so data from older builds
/// and from the web app's backups reads unchanged.
public enum Tier: String, CaseIterable, Codable, Sendable, Identifiable {
    case a = "A", b = "B", c = "C", d = "D"

    public var id: String { rawValue }
}

/// What a number of days is counted in when it is put into words.
public enum PaceUnit: Sendable, Equatable {
    case day, week, month, year
}

/// Days between check-ins for each tier.
public struct Cadences: Equatable, Sendable {
    public var a: Int, b: Int, c: Int, d: Int

    public static let standard = Cadences(a: 21, b: 60, c: 182, d: 365)

    public init(a: Int, b: Int, c: Int, d: Int) {
        self.a = a; self.b = b; self.c = c; self.d = d
    }

    public func days(for tier: Tier) -> Int {
        let n: Int
        switch tier {
        case .a: n = a
        case .b: n = b
        case .c: n = c
        case .d: n = d
        }
        return max(1, n)
    }

    /// The amount and unit a number of days reads best as: 21 is 3 weeks, 60 is 2 months, 365 is 1 year.
    /// The words themselves ("Every 3 weeks") are the app's, in `Wording`, so they can be translated.
    public static func parts(days: Int) -> (count: Int, unit: PaceUnit) {
        let n = max(1, days)
        if n % 7 == 0 && n < 70 { return (n / 7, .week) }
        if (360...366).contains(n) { return (1, .year) }
        if n % 365 == 0 { return (n / 365, .year) }
        if n >= 58 { return (Int((Double(n) / 30.4).rounded()), .month) }
        return (n, .day)
    }
}
