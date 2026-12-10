import Foundation
import Testing
@testable import KeepInTouchCore

@Suite struct DayTests {
    @Test func parsesOnlyRealDays() {
        #expect(Day("2026-11-09") != nil)
        #expect(Day("2026-02-30") == nil)
        #expect(Day("2026-2-3") == nil)
        #expect(Day("") == nil)
    }

    @Test func addsAcrossMonthsYearsAndLeapDays() {
        #expect(Day("2026-10-29")!.adding(days: 21).iso == "2026-11-19")
        #expect(Day("2026-12-31")!.adding(days: 1).iso == "2027-01-01")
        #expect(Day("2028-02-28")!.adding(days: 1).iso == "2028-02-29")
        #expect(Day("2026-03-01")!.adding(days: -1).iso == "2026-02-28")
    }

    @Test func countsDaysAcrossDaylightSaving() {
        // US clocks change on 2026-11-01; the count must still be whole days.
        #expect(Day("2026-10-31")!.days(until: Day("2026-11-02")!) == 2)
        #expect(Day("2026-11-09")!.days(until: Day("2026-11-01")!) == -8)
    }

    @Test func usesTheCalendarsTimeZone() {
        var tokyo = Calendar(identifier: .gregorian); tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        var la = Calendar(identifier: .gregorian); la.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let instant = Date(timeIntervalSince1970: 1_794_182_400) // 2026-11-09 00:00 UTC
        #expect(Day(instant, calendar: tokyo).iso == "2026-11-09")
        #expect(Day(instant, calendar: la).iso == "2026-11-08")
        #expect(Day(Day("2026-11-09")!.date(calendar: la), calendar: la).iso == "2026-11-09")
    }
}

@Suite struct ScheduleTests {
    let today = Day("2026-11-09")!
    let cad = Cadences.standard

    @Test func checkInMovesAFullCadence() {
        #expect(Schedule.afterCheckIn(on: today, tier: .a, cadences: cad).iso == "2026-11-30")
        #expect(Schedule.afterCheckIn(on: today, tier: .d, cadences: cad).iso == "2027-11-09")
    }

    @Test func nextIsNeverBeforeToday() {
        #expect(Schedule.next(lastContact: nil, tier: .b, cadences: cad, today: today) == today)
        #expect(Schedule.next(lastContact: Day("2026-01-01"), tier: .a, cadences: cad, today: today) == today)
        #expect(Schedule.next(lastContact: Day("2026-11-01"), tier: .a, cadences: cad, today: today).iso == "2026-11-22")
    }

    @Test func spreadStaysInsideTheCycle() {
        var rng = SystemRandomNumberGenerator()
        for _ in 0..<200 {
            let d = Schedule.spread(tier: .a, cadences: cad, today: today, using: &rng)
            #expect((0..<21).contains(today.days(until: d)))
        }
    }

    /// The words are the app's; this is the amount and unit they are built from.
    @Test func daysReadAsTheUnitThatSuitsThem() {
        func parts(_ n: Int) -> String { let p = Cadences.parts(days: n); return "\(p.count) \(p.unit)" }
        let s = Cadences.standard
        #expect(Tier.allCases.map { parts(s.days(for: $0)) } == ["3 week", "2 month", "6 month", "1 year"])
        #expect(parts(7) == "1 week")
        #expect(parts(1) == "1 day")
        #expect(parts(30) == "30 day")
        #expect(parts(45) == "45 day")
        #expect(parts(60) == "2 month")
        #expect(parts(730) == "2 year")
        #expect(parts(0) == "1 day")
        #expect(Cadences(a: 0, b: 60, c: 182, d: 365).days(for: .a) == 1)
    }
}

@Suite struct ReachOutTests {
    @Test func messageAndCallKeepTheCountryCode() {
        #expect(ReachOut.message(phone: "+1 (555) 123-4567")?.absoluteString == "sms:+15551234567")
        #expect(ReachOut.call(phone: "(555) 123-4567")?.absoluteString == "tel:5551234567")
        #expect(ReachOut.message(phone: "n/a") == nil)
    }

    @Test func whatsAppAlwaysGetsAnInternationalNumber() {
        #expect(ReachOut.whatsApp(phone: "+44 7700 900123", defaultCountryCode: "1")?.absoluteString == "https://wa.me/447700900123")
        #expect(ReachOut.whatsApp(phone: "(555) 123-4567", defaultCountryCode: "1")?.absoluteString == "https://wa.me/15551234567")
        #expect(ReachOut.whatsApp(phone: "07700 900123", defaultCountryCode: "+44")?.absoluteString == "https://wa.me/447700900123")
        #expect(ReachOut.whatsApp(phone: "0044 7700 900123", defaultCountryCode: "1")?.absoluteString == "https://wa.me/447700900123")
    }

    @Test func emailLinks() {
        #expect(ReachOut.email(" laura@x.com ")?.absoluteString == "mailto:laura@x.com")
        #expect(ReachOut.email("not an email") == nil)
    }
}

@Suite struct WebBackupTests {
    @Test func readsAWebAppBackup() throws {
        let json = """
        {"app":"keep-in-touch","format":1,"exportedAt":"2026-10-29T05:00:00.000Z",
         "settings":{"cad":{"A":14,"B":60,"C":182,"D":365},"goal":5},
         "contacts":[
           {"id":"abc","name":" Laura Ortiz ","tier":"A","email":"laura@x.com","phone":"+1 555 123 4567","city":"Chicago",
            "tags":["runner","client"],"notes":"Met at the marathon","lastContact":"2026-10-20","nextContact":"2026-11-10",
            "metOn":null,"log":[{"date":"2026-10-20","channel":"Call","note":"New job"},{"date":"bad","channel":"x","note":""}],
            "createdAt":"2026-09-01"},
           {"name":"","tier":"B"},
           {"name":"No Tier","tier":"Z"}
         ]}
        """
        let b = try WebBackup(data: Data(json.utf8))
        #expect(b.cadences == Cadences(a: 14, b: 60, c: 182, d: 365))
        #expect(b.goal == 5)
        #expect(b.contacts.count == 2)
        let laura = b.contacts[0]
        #expect(laura.name == "Laura Ortiz")
        #expect(laura.tier == .a)
        #expect(laura.tags == ["runner", "client"])
        #expect(laura.lastContact?.iso == "2026-10-20")
        #expect(laura.nextContact?.iso == "2026-11-10")
        #expect(laura.metOn == nil)
        #expect(laura.log == [WebBackup.Entry(date: Day("2026-10-20")!, channel: "Call", note: "New job")])
        #expect(b.contacts[1].tier == .c)
    }

    @Test func acceptsABareArrayAndRejectsOtherFiles() throws {
        #expect(try WebBackup(data: Data(#"[{"name":"Sam"}]"#.utf8)).contacts.count == 1)
        #expect(throws: (any Error).self) { try WebBackup(data: Data(#"{"hello":1}"#.utf8)) }
        #expect(throws: (any Error).self) { try WebBackup(data: Data("not json".utf8)) }
    }
}

@Suite struct RulesTests {
    let today = Day("2026-12-09")!

    @Test func elapsedRoundsDown() {
        #expect(Elapsed(days: 0) == .today)
        #expect(Elapsed(days: -3) == .today)
        #expect(Elapsed(days: 1) == .yesterday)
        #expect(Elapsed(days: 12) == .days(12))
        #expect(Elapsed(days: 14) == .weeks(2))
        #expect(Elapsed(days: 69) == .weeks(9))
        #expect(Elapsed(days: 83) == .weeks(11))
        #expect(Elapsed(days: 84) == .months(2))
        // 28 June to 9 December is 164 days: five months, not yet six.
        #expect(Day("2026-06-28")!.days(until: today) == 164)
        #expect(Elapsed(days: 164) == .months(5))
        #expect(Elapsed(days: 364) == .months(11))
        #expect(Elapsed(days: 365) == .years(1))
        #expect(Elapsed(days: 800) == .years(2))
    }

    @Test func ringEmptiesAcrossTheInterval() {
        #expect(Warmth.fraction(lastContact: nil, intervalDays: 60, today: today) == nil)
        #expect(Warmth.fraction(lastContact: today, intervalDays: 60, today: today) == 1)
        #expect(Warmth.fraction(lastContact: today.adding(days: -30), intervalDays: 60, today: today) == 0.5)
        #expect(Warmth.fraction(lastContact: today.adding(days: -60), intervalDays: 60, today: today) == 0)
        #expect(Warmth.fraction(lastContact: today.adding(days: -200), intervalDays: 60, today: today) == 0)
        // A date in the future can't overfill the ring.
        #expect(Warmth.fraction(lastContact: today.adding(days: 3), intervalDays: 60, today: today) == 1)
    }

    @Test func birthdaysComeRoundEachYear() {
        #expect(Birthday.daysUntil(month: 12, day: 9, from: today) == 0)
        #expect(Birthday.daysUntil(month: 12, day: 11, from: today) == 2)
        #expect(Birthday.daysUntil(month: 3, day: 14, from: today) == 95)
        #expect(Birthday.daysUntil(month: 12, day: 8, from: today) == 364)
        // 29 February falls on 28 February in a year without one.
        #expect(Birthday.daysUntil(month: 2, day: 29, from: Day("2027-02-27")!) == 1)
        #expect(Birthday.daysUntil(month: 2, day: 29, from: Day("2028-02-27")!) == 2)
        #expect(Birthday.daysUntil(month: 13, day: 1, from: today) == nil)
        #expect(Birthday.daysUntil(month: 4, day: 31, from: today) == nil)
    }

    private func entry(_ id: String, _ tier: Tier = .b, next: Int, last: Int? = -100, later: Int? = nil, birthday: Int? = nil) -> DailyList.Entry<String> {
        DailyList.Entry(id: id, tier: tier, name: id, next: today.adding(days: next), last: last.map { today.adding(days: $0) },
                        laterOn: later.map { today.adding(days: $0) }, birthdayIn: birthday)
    }

    @Test func todayIsCappedAndTheRestWait() {
        let people = (1...8).map { entry("p\($0)", next: -$0) }
        let list = DailyList.build(people, today: today, perDay: 5)
        // Whoever has waited longest comes first.
        #expect(list.shown == ["p8", "p7", "p6", "p5", "p4"])
        #expect(list.waiting == ["p3", "p2", "p1"])
        #expect(list.done.isEmpty)
    }

    @Test func groupComesBeforeHowLongSomeoneHasWaited() {
        let list = DailyList.build([entry("friend", .b, next: -30), entry("family", .a, next: -1)], today: today, perDay: 5)
        #expect(list.shown == ["family", "friend"])
    }

    @Test func beingInTouchOrChoosingLaterUsesUpAPlace() {
        var people = (1...8).map { entry("p\($0)", next: -$0) }
        people.append(entry("done", next: 60, last: 0))
        people.append(entry("later", next: 7, later: 0))
        let list = DailyList.build(people, today: today, perDay: 5)
        #expect(list.done == ["done"])
        #expect(list.shown == ["p8", "p7", "p6"])
        #expect(list.waiting.count == 5)
        // Once the day's places are used, the list is finished even though people are waiting.
        let full = DailyList.build(people + (1...3).map { entry("d\($0)", next: 60, last: 0) }, today: today, perDay: 5)
        #expect(full.shown.isEmpty)
        #expect(full.waiting.count == 8)
        #expect(full.done.count == 4)
    }

    @Test func aBirthdayPutsSomeoneOnTheListEarly() {
        let list = DailyList.build([
            entry("due", next: 0),
            entry("friday", next: 20, last: -40, birthday: 2),
            entry("next week", next: 20, last: -40, birthday: 5),
            entry("spoke on monday", next: 20, last: -2, birthday: 0),
            entry("said later", next: 20, last: -40, later: -1, birthday: 1),
        ], today: today, perDay: 5)
        #expect(list.shown == ["due", "friday"])
        #expect(list.waiting.isEmpty)
        // With one place, the birthday gets it and the other person waits.
        let tight = DailyList.build([entry("due", next: 0), entry("friday", next: 20, last: -40, birthday: 2)], today: today, perDay: 1)
        #expect(tight.shown == ["friday"])
        #expect(tight.waiting == ["due"])
    }

    @Test func aNewBatchArrivesAFewAtATime() {
        let days = Schedule.arrivals(count: 9, today: today, perDay: 3)
        #expect(days.map { today.days(until: $0) } == [0, 0, 1, 1, 1, 2, 2, 2, 3])
        #expect(Schedule.arrivals(count: 1, today: today, perDay: 5) == [today])
        #expect(Schedule.arrivals(count: 0, today: today, perDay: 5).isEmpty)
    }

    @Test func ownPaceBeatsTheGroup() {
        let s = Cadences.standard
        #expect(s.days(for: .b, ownPace: 0) == 60)
        #expect(s.days(for: .b, ownPace: 14) == 14)
        #expect(Schedule.afterContact(on: today, intervalDays: 60, today: today).iso == "2027-02-07")
        // Logged late for a date long ago: the next reminder is today, never in the past.
        #expect(Schedule.afterContact(on: today.adding(days: -90), intervalDays: 60, today: today) == today)
        #expect(Schedule.afterContact(on: today.adding(days: -10), intervalDays: 60, today: today) == today.adding(days: 50))
    }

    @Test func lookBackCountsPeopleAndLongGaps() {
        let d = { (s: String) in Day(s)! }
        let contacts: [(person: String, day: Day)] = [
            ("a", d("2026-11-03")), ("a", d("2026-11-20")), ("a", d("2026-04-01")),   // 216 days before 3 November
            ("b", d("2026-11-10")), ("b", d("2026-10-01")),
            ("c", d("2026-11-30")),                                                    // first ever: not a long gap
            ("d", d("2026-10-15")),
        ]
        #expect(LookBack.summary(contacts: contacts, month: "2026-11") == .init(people: 3, afterLongGap: 1))
        #expect(LookBack.summary(contacts: contacts, month: "2026-10") == .init(people: 2, afterLongGap: 0))
        #expect(LookBack.summary(contacts: contacts, month: "2026-09") == .init(people: 0, afterLongGap: 0))
    }

    @Test func aBackupReadsBackWhatWasWritten() throws {
        let person = WebBackup.Contact(
            name: "Aditi Rao", tier: .b, email: "aditi@example.com", phone: "+44 7700 900123",
            lastContact: Day("2026-06-28"), nextContact: Day("2026-08-27"),
            log: [.init(date: Day("2026-06-28")!, channel: "Call", note: "Her new job")],
            ownPace: 30, birthdayMonth: 3, birthdayDay: 14, howMet: "University, 2011")
        let justAdded = WebBackup.Contact(name: "Elena Rossi", tier: .d)
        let data = try WebBackup.encode(contacts: [person, justAdded], cadences: Cadences(a: 14, b: 60, c: 182, d: 365))
        let back = try WebBackup(data: data)
        #expect(back.cadences == Cadences(a: 14, b: 60, c: 182, d: 365))
        #expect(back.contacts.count == 2)
        let a = back.contacts[0]
        #expect(a.name == "Aditi Rao" && a.tier == .b && a.phone == "+44 7700 900123")
        #expect(a.lastContact?.iso == "2026-06-28" && a.nextContact?.iso == "2026-08-27")
        #expect(a.log == [.init(date: Day("2026-06-28")!, channel: "Call", note: "Her new job")])
        #expect(a.ownPace == 30 && a.birthdayMonth == 3 && a.birthdayDay == 14 && a.howMet == "University, 2011")
        #expect(back.contacts[1].lastContact == nil && back.contacts[1].log.isEmpty)
    }

    @Test func thisEveningIsSevenOrAnHourFromNow() {
        #expect(Evening.minutes(now: 9 * 60) == 19 * 60)
        #expect(Evening.minutes(now: 17 * 60 + 59) == 19 * 60)
        #expect(Evening.minutes(now: 18 * 60) == 19 * 60)
        #expect(Evening.minutes(now: 20 * 60 + 30) == 21 * 60 + 30)
        #expect(Evening.minutes(now: 23 * 60 + 30) == 24 * 60 + 30)
    }
}

@Suite struct WatchSyncTests {
    let today = Day("2026-12-10")!

    func person(_ id: String, _ tier: Tier = .b, next: String, last: String? = nil, later: String? = nil,
                interval: Int = 60, birthday: (Int, Int) = (0, 0)) -> WatchPerson {
        WatchPerson(id: id, name: id.capitalized, tier: tier, next: Day(next)!, last: last.flatMap { Day($0) },
                    laterOn: later.flatMap { Day($0) }, interval: interval,
                    birthdayMonth: birthday.0, birthdayDay: birthday.1)
    }

    var three: [WatchPerson] {
        [person("aditi", next: "2026-09-01", last: "2026-07-01"),
         person("ben", next: "2026-12-01", last: "2026-10-01"),
         person("dev", .a, next: "2026-12-09", last: "2026-11-18", interval: 21)]
    }

    @Test func shortNamesAreStableAndDiffer() {
        #expect(WatchSync.shortID("abc") == WatchSync.shortID("abc"))
        #expect(WatchSync.shortID("abc") != WatchSync.shortID("abd"))
        // 14695981039346656037, FNV-1a's starting value, in base 36: pinned so the rule can't drift.
        #expect(WatchSync.shortID("") == "33niihzj4ux45")
        #expect(WatchSync.shortID("a") == String(0xaf63_dc4c_8601_ec8c as UInt64, radix: 36))
        #expect(WatchSync.shortID(String(repeating: "x", count: 300)).count <= 13)
    }

    @Test func theWatchWorksOutTheSameListAsThePhone() {
        let snapshot = WatchSnapshot(people: three, total: 3, perDay: 5)
        let day = WatchSync.day(base: snapshot, pending: [], today: today)
        #expect(day.state == .list)
        #expect(day.shown.map(\.id) == ["dev", "aditi", "ben"])
    }

    @Test func gotInTouchOnTheWatchShowsAtOnceAndSurvivesAnOlderCopy() {
        let snapshot = WatchSnapshot(people: three, total: 3, perDay: 5)
        let action = WatchAction(id: "a1", kind: .gotInTouch, person: "aditi", day: today)
        let people = WatchSync.people(base: snapshot, pending: [action])
        let aditi = people.first { $0.id == "aditi" }!
        #expect(aditi.last == "2026-12-10")
        #expect(aditi.next == "2027-02-08")
        #expect(WatchSync.day(base: snapshot, pending: [action], today: today).shown.map(\.id) == ["dev", "ben"])

        // A copy sent before the iPhone heard about it doesn't bring the person back.
        let older = WatchSnapshot(people: three, total: 3, perDay: 5, applied: [])
        #expect(WatchSync.stillPending([action], after: older) == [action])
        // Once the iPhone names it, the Watch lets go of it.
        let newer = WatchSnapshot(people: people, total: 3, perDay: 5, applied: ["a1"])
        #expect(WatchSync.stillPending([action], after: newer).isEmpty)
        #expect(WatchSync.people(base: newer, pending: [action]) == people)
    }

    @Test func laterMovesSomeoneAWeekAndUsesUpAPlace() {
        let snapshot = WatchSnapshot(people: three, total: 3, perDay: 2)
        #expect(WatchSync.day(base: snapshot, pending: [], today: today).shown.map(\.id) == ["dev", "aditi"])
        let later = WatchAction(id: "l1", kind: .later, person: "dev", day: today)
        let people = WatchSync.people(base: snapshot, pending: [later])
        #expect(people.first { $0.id == "dev" }!.next == "2026-12-17")
        #expect(people.first { $0.id == "dev" }!.laterOn == "2026-12-10")
        // Ben doesn't take the freed place: Later used it.
        #expect(WatchSync.day(base: snapshot, pending: [later], today: today).shown.map(\.id) == ["aditi"])
    }

    @Test func undoPutsThePersonBackWhetherOrNotThePhoneHasHeard() {
        let snapshot = WatchSnapshot(people: three, total: 3, perDay: 5)
        let before = three[0]
        let done = WatchAction(id: "a1", kind: .gotInTouch, person: "aditi", day: today)
        let undo = WatchAction.undo(done, before: before, day: today)
        #expect(undo.target == "a1")

        // Both still on their way.
        #expect(WatchSync.people(base: snapshot, pending: [done, undo]) == three)

        // The iPhone has saved the first and not yet the Undo.
        let saved = WatchSnapshot(people: WatchSync.people(base: snapshot, pending: [done]), total: 3, perDay: 5, applied: ["a1"])
        #expect(WatchSync.people(base: saved, pending: [done, undo]) == three)

        // Doing an action twice changes nothing more.
        var twice = three
        WatchSync.apply(done, to: &twice); WatchSync.apply(done, to: &twice)
        #expect(twice == WatchSync.people(base: snapshot, pending: [done]))
    }

    @Test func statesWithNoOneToShow() {
        #expect(WatchSync.day(base: nil, pending: [], today: today).state == .waiting)
        #expect(WatchSync.day(base: WatchSnapshot(people: [], total: 0, perDay: 5), pending: [], today: today).state == .setup)

        let one = WatchSnapshot(people: [person("ben", next: "2026-12-01", last: "2026-10-01")], total: 4, perDay: 5)
        let done = WatchAction(id: "a", kind: .gotInTouch, person: "ben", day: today)
        #expect(WatchSync.day(base: one, pending: [done], today: today).state == .allDone(1))

        let ahead = WatchSnapshot(people: [person("ben", next: "2026-12-12", last: "2026-10-13")], total: 4, perDay: 5)
        #expect(WatchSync.day(base: ahead, pending: [], today: today).state == .noOne(next: Day("2026-12-12")))
        // Two days on, with nothing heard from the iPhone, Ben is on the list by himself.
        #expect(WatchSync.day(base: ahead, pending: [], today: Day("2026-12-12")!).shown.map(\.id) == ["ben"])
    }

    @Test func onlyPeopleWhoCouldComeUpSoonAreSent() {
        var people = three
        people.append(person("far", next: "2027-03-01", last: "2026-09-01"))
        people.append(person("soon", next: "2026-12-20", last: "2026-10-20"))
        people.append(person("birthday", next: "2027-04-01", last: "2026-10-01", birthday: (12, 18)))
        people.append(person("latered", next: "2026-12-17", last: "2026-08-01", later: "2026-12-10"))
        people.append(person("done", next: "2027-02-08", last: "2026-12-10"))
        let sent = WatchSync.forWatch(people, today: today, perDay: 5).map(\.id)
        #expect(Set(sent) == ["dev", "aditi", "ben", "soon", "birthday", "latered", "done"])
        #expect(sent.prefix(3) == ["dev", "aditi", "ben"])

        // A long backlog is cut off, keeping today's list.
        let many = (0..<300).map { person("p\($0)", .d, next: "2026-11-01", last: "2025-11-01") } + three
        let cut = WatchSync.forWatch(many, today: today, perDay: 5)
        #expect(cut.count == WatchSync.maxPeople)
        #expect(cut.prefix(3).map(\.id) == ["dev", "aditi", "ben"])
    }

    @Test func aCopyAndAnActionSurviveTheTrip() {
        let snapshot = WatchSnapshot(people: three, total: 214, perDay: 3, hideNames: true, applied: ["x"])
        let back = WatchSnapshot(data: snapshot.data!)!
        #expect(back.sameContent(as: snapshot))
        #expect(snapshot.data!.count < 400)

        let undo = WatchAction.undo(WatchAction(id: "a1", kind: .later, person: "ben", day: today), before: three[1], day: today)
        #expect(WatchAction(data: undo.data!) == undo)
        #expect(WatchSnapshot(data: Data("nonsense".utf8)) == nil)

        var applied: [String] = []
        for n in 0..<70 { applied = WatchSync.remembering("a\(n)", in: applied) }
        #expect(applied.count == WatchSync.appliedKept && applied.last == "a69" && applied.first == "a10")
    }
}
