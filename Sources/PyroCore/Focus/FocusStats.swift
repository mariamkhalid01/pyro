import Foundation

public struct FocusDay: Identifiable, Equatable, Sendable {
    public var day: Date
    public var seconds: TimeInterval
    public var completed: Int
    public var id: Date { day }
}

/// Figures worked out from the saved session history.
public struct FocusStats: Sendable {
    public let records: [FocusRecord]
    public let calendar: Calendar

    public init(_ records: [FocusRecord], calendar: Calendar = .current) {
        self.records = records.filter { $0.phase == .focus }
        self.calendar = calendar
    }

    public func completed(on day: Date) -> Int {
        records.filter { $0.completed && calendar.isDate($0.endedAt, inSameDayAs: day) }.count
    }

    public func seconds(on day: Date) -> TimeInterval {
        records.filter { calendar.isDate($0.endedAt, inSameDayAs: day) }.reduce(0) { $0 + $1.activeSeconds }
    }

    /// One entry per day, oldest first, including days with nothing.
    public func lastDays(_ count: Int, from now: Date) -> [FocusDay] {
        let today = calendar.startOfDay(for: now)
        return (0..<count).reversed().compactMap { back in
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { return nil }
            return FocusDay(day: day, seconds: seconds(on: day), completed: completed(on: day))
        }
    }

    /// Consecutive days with a completed session. Today not being done yet does not break it.
    public func streak(at now: Date) -> Int {
        let days = Set(records.filter(\.completed).map { calendar.startOfDay(for: $0.endedAt) })
        var day = calendar.startOfDay(for: now)
        if !days.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    public var totalSeconds: TimeInterval { records.reduce(0) { $0 + $1.activeSeconds } }
    public var totalCompleted: Int { records.filter(\.completed).count }
}
