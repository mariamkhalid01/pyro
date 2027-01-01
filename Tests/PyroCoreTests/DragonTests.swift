import Testing
@testable import PyroCore

@Suite struct DragonTests {
    @Test func unlocksArriveOnTime() {
        #expect(DragonProgress(sessions: 2).has(.ember) && !DragonProgress(sessions: 2).has(.moss))
        #expect(DragonProgress(sessions: 3).has(.moss))
        #expect(DragonProgress(sessions: 3).justUnlocked == "Moss colours")
        #expect(DragonProgress(sessions: 4).justUnlocked == nil)
    }

    @Test func nextGoalCountsDownAndEnds() {
        let n = DragonProgress(sessions: 4).next
        #expect(n?.name == "Embers effect" && n?.remaining == 1 && n?.fraction == 0.5)
        #expect(DragonProgress(sessions: 0).next?.fraction == 0)
        #expect(DragonProgress(sessions: 100).next == nil)
    }

    @Test func moodFollowsTheDay() {
        #expect(DragonMood.now(finishedToday: 5, streak: 1, hour: 2) == .proud)
        #expect(DragonMood.now(finishedToday: 0, streak: 1, hour: 2) == .sleepy)
        #expect(DragonMood.now(finishedToday: 0, streak: 1, hour: 10) == .hopeful)
    }
}
