import Foundation

/// Counts time spent actually using the Mac, and says when a pause is due.
public struct BreakTracker: Equatable, Sendable {
    public private(set) var active: TimeInterval = 0
    private var last: Date?
    public init() {}

    /// - Parameter idle: seconds since the last key press or mouse movement.
    public mutating func update(now: Date, idle: TimeInterval, every: TimeInterval, rest: TimeInterval = 120) -> Bool {
        defer { last = now }
        // Stepping away, or the Mac sleeping, already counts as a break.
        guard idle < rest, let last, now.timeIntervalSince(last) < rest else { active = 0; return false }
        active += max(0, now.timeIntervalSince(last))
        guard active >= every else { return false }
        active = 0
        return true
    }
    public mutating func reset() { active = 0; last = nil }
}
