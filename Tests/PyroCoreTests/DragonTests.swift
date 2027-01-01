import Foundation
import Testing
@testable import PyroCore

@Suite struct DragonTests {
    @Test func unlocksArriveOnTime() {
        #expect(DragonLook.allCases.map(\.sessions) == [0, 3, 10, 25, 50, 100])
        #expect(DragonProgress(sessions: 2).has(.ember) && !DragonProgress(sessions: 2).has(.moss))
        #expect(DragonProgress(sessions: 3).has(.moss))
        #expect(DragonProgress(sessions: 3).hatched == .moss)
        #expect(DragonProgress(sessions: 4).hatched == nil)
        #expect(DragonProgress(sessions: 0).hatched == nil)
        #expect(DragonProgress(sessions: 15).earnedEffect == .snow)
    }

    @Test func firstDragonIsPyroButKeepsItsSavedName() throws {
        #expect(DragonLook.ember.title == "Pyro")
        #expect(DragonLook(rawValue: "ember") == .ember)
        #expect(DragonLook.allCases.map(\.title) == ["Pyro", "Moss", "Frost", "Amethyst", "Gold", "Shadow"])
    }

    @Test func eggsGrowTowardsHatching() {
        let p = DragonProgress(sessions: 5)
        #expect(p.nextDragon == .frost && p.remaining(.frost) == 5)
        #expect(abs(p.growth(.frost) - 2.0 / 7) < 0.001)
        #expect(p.growth(.moss) == 1 && p.growth(.shadow) == 0)
        #expect(DragonProgress(sessions: 100).nextDragon == nil)
    }

    @Test func clearingHistoryKeepsDragons() {
        var r = DragonRecord()
        #expect(r.waiting(history: 12) == [.moss, .frost])
        r.carried += 12; r.met.formUnion([.moss, .frost])
        #expect(r.progress(history: 0).unlocked == [.ember, .moss, .frost])
        #expect(r.progress(history: 13).hatched == .amethyst)
        #expect(r.waiting(history: 13) == [.amethyst])
    }

    @Test func treasureIsNeverTakenBack() throws {
        var r = DragonRecord()
        let first = r.keep([.firstFlame, .cleanCave]), again = r.keep([.firstFlame])
        #expect(first && !again)
        #expect(r.treasure == [.firstFlame, .cleanCave])
        // A file written before treasure was saved still opens.
        let old = try JSONDecoder().decode(DragonRecord.self, from: Data(#"{"carried":4,"met":["ember","moss"]}"#.utf8))
        #expect(old.carried == 4 && old.treasure == nil)
    }

    @Test func upgradingDoesNotRepeatOldUnlocks() {
        #expect(DragonRecord.upgrading(history: 30).waiting(history: 30).isEmpty)
        #expect(DragonRecord.upgrading(history: 30).waiting(history: 50) == [.gold])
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
