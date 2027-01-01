import Foundation
import Testing
@testable import PyroCore

@Suite struct DragonTests {
    @Test func accessoriesArriveOnTime() {
        #expect(Accessory.allCases.map(\.sessions) == [1, 3, 6, 10, 18, 25, 50, 100])
        #expect(DragonProgress(sessions: 0).wardrobe.isEmpty && DragonProgress(sessions: 0).earned == nil)
        #expect(DragonProgress(sessions: 1).earned == .scarf)
        #expect(DragonProgress(sessions: 4).earned == nil)
        #expect(DragonProgress(sessions: 15).earnedEffect == .snow)
        #expect(DragonProgress(sessions: 100).wardrobe == Accessory.allCases && DragonProgress(sessions: 100).next == nil)
    }

    @Test func accessoriesAndEffectsNeverArriveTogether() {
        #expect(Set(Accessory.allCases.map(\.sessions)).isDisjoint(with: DragonEffect.allCases.map(\.sessions)))
    }

    @Test func nearnessCountsFromTheLastAccessory() {
        let p = DragonProgress(sessions: 8)
        #expect(p.next == .bowTie && p.remaining(.bowTie) == 2)
        #expect(p.nearness(.bowTie) == 0.5)
        #expect(p.nearness(.scarf) == 1 && p.nearness(.amulet) == 0)
        #expect(DragonProgress(sessions: 0).nearness(.scarf) == 0)
    }

    @Test func onlyOneThingInEachPlace() {
        var r = DragonRecord()
        r.putOn(.sprout); r.putOn(.glasses); r.putOn(.scarf)
        #expect(r.worn == [.sprout, .glasses, .scarf])
        r.putOn(.crown)
        #expect(r.worn == [.crown, .glasses, .scarf])
        #expect(r.new(history: 50) == [.bowTie, .wizardHat, .sunglasses])
        r.takeOff(.glasses)
        #expect(r.worn == [.crown, .scarf])
        for place in Accessory.Place.allCases { #expect(Accessory.allCases.contains { $0.place == place }) }
    }

    @Test func clearingHistoryKeepsAccessories() {
        var r = DragonRecord()
        #expect(r.new(history: 4) == [.scarf, .sprout])
        r.see(history: 4); r.putOn(.sprout); r.carried += 4
        #expect(r.progress(history: 0).wardrobe == [.scarf, .sprout] && r.worn == [.sprout])
        #expect(r.new(history: 0).isEmpty)
        #expect(r.progress(history: 2).earned == .glasses && r.new(history: 2) == [.glasses])
    }

    @Test func treasureIsNeverTakenBack() {
        var r = DragonRecord()
        let first = r.keep([.firstFlame, .cleanCave]), again = r.keep([.firstFlame])
        #expect(first && !again)
        #expect(r.treasure == [.firstFlame, .cleanCave])
    }

    @Test func recordsFromOtherVersionsStillOpen() throws {
        func open(_ json: String) throws -> DragonRecord { try JSONDecoder().decode(DragonRecord.self, from: Data(json.utf8)) }
        // From when there were several dragons.
        let old = try open(#"{"carried":30,"met":["ember","moss"],"treasure":["firstFlame"]}"#)
        #expect(old.carried == 30 && old.treasure == [.firstFlame] && old.worn.isEmpty)
        #expect(old.progress(history: 0).wardrobe.contains(.sunglasses))
        // Something this version has never heard of, and two hats.
        let odd = try open(#"{"carried":4,"worn":["jetpack","sprout","crown"],"treasure":["unheardOf"]}"#)
        #expect(odd.worn == [.crown] && odd.treasure.isEmpty && odd.carried == 4)
        var r = DragonRecord(); r.carried = 7; r.putOn(.glasses); r.see(history: 0); _ = r.keep([.tenHours])
        #expect(try JSONDecoder().decode(DragonRecord.self, from: JSONEncoder().encode(r)) == r)
    }

    @Test func moodFollowsTheDay() {
        #expect(DragonMood.now(finishedToday: 5, streak: 1, hour: 2) == .proud)
        #expect(DragonMood.now(finishedToday: 0, streak: 1, hour: 2) == .sleepy)
        #expect(DragonMood.now(finishedToday: 0, streak: 1, hour: 10) == .hopeful)
    }

    private var utc: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func done(_ day: Int, _ hour: Int, minutes: Double = 25, completed: Bool = true) -> FocusRecord {
        let end = utc.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour))!
        return FocusRecord(phase: .focus, label: "", startedAt: end.addingTimeInterval(-minutes * 60), endedAt: end, activeSeconds: minutes * 60, completed: completed)
    }

    @Test func treasuresComeFromRealSessions() {
        #expect(Treasure.earned([], cleaned: false).isEmpty)
        #expect(Treasure.earned([done(1, 12, completed: false)], cleaned: true, calendar: utc) == [.cleanCave])
        #expect(Treasure.earned([done(1, 7)], cleaned: false, calendar: utc) == [.firstFlame, .earlyWings])
        #expect(Treasure.earned([done(1, 23, minutes: 60)], cleaned: false, calendar: utc) == [.firstFlame, .nightWatch, .deepDive])
        #expect(Treasure.earned((1...7).map { done($0, 12) }, cleaned: false, calendar: utc).contains(.steadyFire))
        #expect(!Treasure.earned([1, 2, 3, 5, 6, 7, 8].map { done($0, 12) }, cleaned: false, calendar: utc).contains(.steadyFire))
        #expect(Treasure.earned((10...13).map { done(1, $0) }, cleaned: false, calendar: utc).contains(.fullHoard))
    }
}

@Suite struct BirthdayTests {
    private let utc = TimeZone(identifier: "UTC")!
    private func at(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }
    private func plan(_ m: Int, _ d: Int) -> BirthdayPlan { var p = BirthdayPlan(); p.date = YearlyDate(month: m, day: d); return p }

    @Test func dueOnlyOnTheDay() {
        let p = plan(6, 14)
        #expect(!p.isDue(at: at("2027-06-13T23:59:59Z"), in: utc))
        #expect(p.isDue(at: at("2027-06-14T00:00:00Z"), in: utc))
        #expect(p.isDue(at: at("2027-06-14T23:59:59Z"), in: utc))
        #expect(!p.isDue(at: at("2027-06-15T00:00:00Z"), in: utc))
        #expect(!BirthdayPlan().isDue(at: at("2027-06-14T12:00:00Z"), in: utc))
    }

    @Test func oncePerBirthdayEvenAfterRestart() throws {
        var p = plan(6, 14)
        p.markCelebrated(at: at("2027-06-14T09:00:00Z"), in: utc)
        let reloaded = try JSONDecoder().decode(BirthdayPlan.self, from: JSONEncoder().encode(p))
        #expect(!reloaded.isDue(at: at("2027-06-14T18:00:00Z"), in: utc))
        #expect(reloaded.isDue(at: at("2028-06-14T09:00:00Z"), in: utc))
    }

    @Test func usesLocalDateAndSurvivesTravel() {
        var p = plan(1, 1)
        let auckland = TimeZone(identifier: "Pacific/Auckland")!, honolulu = TimeZone(identifier: "Pacific/Honolulu")!
        let moment = at("2026-12-31T12:00:00Z") // Already 1 January in Auckland, still 31 December in Honolulu.
        #expect(p.isDue(at: moment, in: auckland) && !p.isDue(at: moment, in: honolulu))
        p.markCelebrated(at: moment, in: auckland)
        // Flying west brings 1 January round a second time. It is the same birthday.
        #expect(!p.isDue(at: at("2027-01-01T20:00:00Z"), in: honolulu))
    }

    @Test func wrongClockDoesNotBlockTheRealBirthday() {
        var p = plan(6, 14)
        p.markCelebrated(at: at("2031-06-14T09:00:00Z"), in: utc)
        #expect(p.isDue(at: at("2027-06-14T09:00:00Z"), in: utc))
    }

    @Test func leapDay() {
        let p = plan(2, 29)
        #expect(p.isDue(at: at("2028-02-29T10:00:00Z"), in: utc) && !p.isDue(at: at("2028-02-28T10:00:00Z"), in: utc))
        #expect(p.isDue(at: at("2027-02-28T10:00:00Z"), in: utc) && !p.isDue(at: at("2027-03-01T10:00:00Z"), in: utc))
    }

    @Test func offMeansOffAndCorrectionsCount() {
        var p = plan(6, 14); p.enabled = false
        #expect(!p.isDue(at: at("2027-06-14T10:00:00Z"), in: utc))
        p.enabled = true; p.markCelebrated(at: at("2027-06-14T10:00:00Z"), in: utc)
        p.date = YearlyDate(month: 6, day: 15)
        #expect(p.isDue(at: at("2027-06-15T10:00:00Z"), in: utc))
    }

    @Test func messageUsesTheName() {
        var p = plan(6, 14)
        #expect(p.celebration.title == "Happy birthday!")
        p.name = "  Mina "
        #expect(p.celebration.title == "Happy birthday, Mina!")
        #expect(YearlyDate(month: 4, day: 31).day == 30)
    }
}
