import Foundation
import Testing
@testable import PyroCore

private let t0 = Date(timeIntervalSince1970: 1_750_000_000)

@Suite struct FocusEngineTests {
    @Test func finishesExactlyOnce() {
        var e = FocusEngine()
        e.start(.focus, minutes: 25, label: "Thesis", at: t0)
        #expect(e.finishIfDue(at: t0 + 1499) == nil)
        let done = e.finishIfDue(at: t0 + 1501)
        #expect(done?.completed == true)
        #expect(done?.activeSeconds == 1500)
        #expect(done?.label == "Thesis")
        #expect(e.finishIfDue(at: t0 + 1600) == nil)
        #expect(!e.isActive)
    }

    @Test func pausedTimeIsNotCounted() {
        var e = FocusEngine()
        e.start(.focus, minutes: 10, at: t0)
        e.pause(at: t0 + 60)
        #expect(e.isPaused)
        #expect(e.remaining(at: t0 + 5000) == 540)
        #expect(e.finishIfDue(at: t0 + 5000) == nil)
        e.resume(at: t0 + 5000)
        let record = e.cancel(at: t0 + 5030)
        #expect(record?.activeSeconds == 90)
        #expect(record?.completed == false)
    }

    @Test func extendingWorksWhilePaused() {
        var e = FocusEngine()
        e.start(.rest, minutes: 5, at: t0)
        e.pause(at: t0 + 60)
        e.extend(minutes: 5)
        #expect(e.remaining(at: t0 + 60) == 540)
    }

    @Test func startingReplacesAndReportsTheOldSession() {
        var e = FocusEngine()
        e.start(.focus, minutes: 25, at: t0)
        let old = e.start(.rest, minutes: 5, at: t0 + 120)
        #expect(old?.phase == .focus)
        #expect(old?.activeSeconds == 120)
        #expect(e.session?.phase == .rest)
    }

    @Test func staleSessionIsDroppedButALiveOneIsKept() {
        var e = FocusEngine()
        e.start(.focus, minutes: 25, at: t0)
        e.discardIfStale(at: t0 + 60)
        #expect(e.isActive)
        e.discardIfStale(at: t0 + 9000)
        #expect(!e.isActive)
    }

    @Test func durationIsClamped() {
        var e = FocusEngine()
        e.start(.focus, minutes: -4, at: t0)
        #expect(e.session?.duration == 60)
    }
}

@Suite struct FocusStatsTests {
    private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func record(daysAgo: Int, completed: Bool = true, phase: FocusPhase = .focus) -> FocusRecord {
        let end = t0 - TimeInterval(daysAgo * 86400)
        return FocusRecord(phase: phase, label: "", startedAt: end - 1500, endedAt: end, activeSeconds: 1500, completed: completed)
    }

    @Test func streakSurvivesAnUnfinishedToday() {
        let s = FocusStats([record(daysAgo: 1), record(daysAgo: 2), record(daysAgo: 4)], calendar: calendar)
        #expect(s.streak(at: t0) == 2)
    }

    @Test func abandonedSessionsAndBreaksDoNotCount() {
        let s = FocusStats([record(daysAgo: 0, completed: false), record(daysAgo: 0, phase: .rest)], calendar: calendar)
        #expect(s.streak(at: t0) == 0)
        #expect(s.completed(on: t0) == 0)
        #expect(s.seconds(on: t0) == 1500)
    }

    @Test func daysAreOldestFirstWithGaps() {
        let days = FocusStats([record(daysAgo: 0), record(daysAgo: 2)], calendar: calendar).lastDays(3, from: t0)
        #expect(days.map(\.completed) == [1, 0, 1])
    }
}

@Suite struct JSONStoreTests {
    private func tempDir() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("pyro-\(UUID().uuidString)") }

    @Test func roundTrips() {
        let dir = tempDir(); defer { try? FileManager.default.removeItem(at: dir) }
        let store = JSONStore<[String: Int]>(name: "x", directory: dir)
        #expect(store.load() == nil)
        #expect(store.save(["a": 1]))
        #expect(store.load() == ["a": 1])
    }

    @Test func unreadableFileIsKeptAside() throws {
        let dir = tempDir(); defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = JSONStore<[String: Int]>(name: "x", directory: dir)
        try Data("not json".utf8).write(to: store.url)
        #expect(store.load() == nil)
        let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        #expect(names.count == 1 && names[0].contains("unreadable"))
    }
}
