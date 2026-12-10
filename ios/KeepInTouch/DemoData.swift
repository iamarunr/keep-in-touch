#if DEBUG
import Foundation
import SwiftData
import KeepInTouchCore

/// Made-up people for trying the app in the simulator. Launch with one of:
/// `-seedDemo` (an ordinary day), `-seedMany` (more than the day's limit), `-seedDayOne` (just set up).
/// Never use these on the Mac build: it is signed in to iCloud, so they would sync into real data.
@MainActor
enum DemoData {
    static func seedIfAsked(context: ModelContext, existing: [Person]) {
        let args = ProcessInfo.processInfo.arguments
        guard existing.isEmpty else { return }
        if args.contains("-seedDayOne") { return dayOne(context) }
        guard args.contains("-seedDemo") || args.contains("-seedMany") else { return }

        let today = Day.today()
        let friday = today.adding(days: 2)
        let birthday = (Int(friday.iso.dropFirst(5).prefix(2)) ?? 1, Int(friday.iso.suffix(2)) ?? 1)
        // name, group, phone, email, days since last contact (nil = just added), note, birthday, how you met
        var rows: [(String, Tier, String, String, Int?, String, (Int, Int)?, String)] = [
            ("Aditi Rao", .b, "+44 7700 900123", "aditi@example.com", 164, "Her new job at the hospital. Starts nights in the autumn.", (3, 14), "University, 2011"),
            ("Ben Carter", .b, "+1 (555) 010-0102", "", 65, "Moving to Leeds", nil, ""),
            ("Dev Shah", .a, "+1 (555) 010-0103", "dev@example.com", 7, "The house move", birthday, ""),
            ("Grace Lin", .a, "+1 (555) 010-0104", "", 18, "Her marathon", nil, ""),
            ("Chloe Martin", .b, "+1 (555) 010-0105", "chloe@example.com", 12, "The wedding plans", (6, 2), ""),
            ("Elena Rossi", .d, "", "elena@example.com", 1, "", nil, ""),
            ("Farid Omar", .c, "+1 (555) 010-0107", "", nil, "", (1, 20), ""),
            ("Mina Park", .c, "+1 (555) 010-0108", "mina@example.com", 150, "", nil, ""),
            ("Tom Becker", .d, "", "", 340, "Met at the design meetup", nil, "Design meetup"),
            ("Alexandria Konstantinopoulos-Montgomery", .c, "+1 (555) 010-0110", "", 170, "", nil, ""),
        ]
        if args.contains("-seedMany") {
            let extra = ["Arjun Reddy", "Maya Iyer", "Mark Jensen", "Emma Schulz", "Zofia Nowak", "Luis Ortega", "Hana Sato", "Noor Ali", "Ivy Chen"]
            rows += extra.enumerated().map { i, name in (name, .b, "+1 (555) 010-02\(10 + i)", "", 70 + i * 9, "", nil, "") }
        }
        let cadences = Cadences.standard
        for (name, tier, phone, email, ago, note, bday, howMet) in rows {
            let last = ago.map { today.adding(days: -$0) }
            let next = last.map { Schedule.afterContact(on: $0, intervalDays: cadences.days(for: tier), today: today) } ?? today.adding(days: 3)
            let person = Person(name: name, tier: tier, email: email, phone: phone, lastContact: last, nextContact: next,
                                birthdayMonth: bday?.0 ?? 0, birthdayDay: bday?.1 ?? 0, howMet: howMet)
            context.insert(person)
            if let last {
                let entry = CheckIn(date: last, channel: "Call", note: note)
                context.insert(entry)
                entry.person = person
            }
        }
    }

    private static func dayOne(_ context: ModelContext) {
        let today = Day.today()
        let names: [(String, Tier)] = [("Dev Shah", .a), ("Aditi Rao", .b), ("Chloe Martin", .b), ("Ben Carter", .c), ("Elena Rossi", .d)]
        let days = Schedule.arrivals(count: names.count, today: today, perDay: Keys.perDay())
        for ((name, tier), day) in zip(names, days) {
            context.insert(Person(name: name, tier: tier, phone: "+1 (555) 010-0100", nextContact: day))
        }
    }
}
#endif
