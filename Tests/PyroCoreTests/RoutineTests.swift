import Foundation
import Testing
@testable import PyroCore

@Suite struct RoutineTests {
    private let calendar: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    /// 2026-06-10 is a Wednesday.
    private func at(_ day: Int, _ h: Int, _ m: Int) -> Date { calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: h, minute: m))! }
    private func weekday9(_ days: Set<Int> = [2, 3, 4, 5, 6]) -> Routine { Routine(name: "r", trigger: .schedule(hour: 9, minute: 0, weekdays: days), steps: [.notify("x")]) }

    @Test func nextRunSkipsTheWeekend() {
        #expect(weekday9().nextRun(after: at(10, 8, 0), calendar: calendar) == at(10, 9, 0))
        #expect(weekday9().nextRun(after: at(10, 9, 0), calendar: calendar) == at(11, 9, 0))
        #expect(weekday9().nextRun(after: at(12, 10, 0), calendar: calendar) == at(15, 9, 0))
        var off = weekday9(); off.enabled = false
        #expect(off.nextRun(after: at(10, 8, 0), calendar: calendar) == nil)
    }

    @Test func runsOnceAndNotHoursLate() {
        let r = weekday9()
        #expect(r.isDue(since: at(10, 8, 59), now: at(10, 9, 0), calendar: calendar))
        #expect(!r.isDue(since: at(10, 9, 0), now: at(10, 9, 1), calendar: calendar))
        #expect(r.isDue(since: at(10, 7, 0), now: at(10, 9, 20), calendar: calendar))
        #expect(!r.isDue(since: at(10, 7, 0), now: at(10, 13, 0), calendar: calendar))
    }

    @Test func templatesAreValidAndSurviveSaving() throws {
        for (_, _, r) in Routine.templates {
            #expect(r.problem == nil)
            #expect(try JSONDecoder().decode(Routine.self, from: JSONEncoder().encode(r)) == r)
        }
    }

    @Test func rejectsLoopsAndBlanks() {
        #expect(Routine(name: "a", trigger: .focusStarted, steps: [.focus(minutes: 5, label: "")]).problem != nil)
        #expect(Routine(name: "a", trigger: .focusStarted, steps: [.action("focus.start")]).problem != nil)
        #expect(Routine(name: "a", steps: []).problem != nil)
        #expect(Routine(name: "a", steps: [.website("file:///etc")]).problem != nil)
        #expect(Routine(name: "a", trigger: .schedule(hour: 1, minute: 1, weekdays: []), steps: [.notify("x")]).problem != nil)
    }

    @Test func unattendedCleaningNeverIncludesTheTrashOrDownloads() {
        #expect(!RoutineStep.cleanable.contains(.trash) && !RoutineStep.cleanable.contains(.installers) && !RoutineStep.cleanable.contains(.developer))
    }
}
