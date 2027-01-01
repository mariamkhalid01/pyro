import Foundation

/// Notices a key being held, from its press and release events. Used for the keyboard lock's escape.
public struct HoldDetector: Sendable {
    public let needed: TimeInterval
    private var since: Date?
    public init(seconds: TimeInterval) { needed = seconds }

    /// Repeats sent while a key is down do not restart the count.
    public mutating func press(at now: Date) { if since == nil { since = now } }
    public mutating func release() { since = nil }
    public func progress(at now: Date) -> Double { since.map { min(1, max(0, now.timeIntervalSince($0) / needed)) } ?? 0 }
    public func isHeld(at now: Date) -> Bool { progress(at: now) >= 1 }
}
