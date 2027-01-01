import Foundation

public enum FocusPhase: String, Codable, CaseIterable, Sendable {
    case focus, rest, longRest

    public var title: String {
        switch self {
        case .focus: return "Focus"
        case .rest: return "Break"
        case .longRest: return "Long break"
        }
    }
    public var isBreak: Bool { self != .focus }
}

/// A finished or abandoned session.
public struct FocusRecord: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var phase: FocusPhase
    public var label: String
    public var startedAt: Date
    public var endedAt: Date
    /// Time the clock actually ran, without pauses.
    public var activeSeconds: TimeInterval
    public var completed: Bool

    public init(id: UUID = UUID(), phase: FocusPhase, label: String, startedAt: Date, endedAt: Date, activeSeconds: TimeInterval, completed: Bool) {
        self.id = id; self.phase = phase; self.label = label
        self.startedAt = startedAt; self.endedAt = endedAt
        self.activeSeconds = activeSeconds; self.completed = completed
    }
}

/// The timer's rules. It owns no clock or timer, so tests can drive time directly.
public struct FocusEngine: Codable, Equatable, Sendable {
    public struct Session: Codable, Equatable, Sendable {
        public var phase: FocusPhase
        public var label: String
        public var duration: TimeInterval
        public var startedAt: Date
        /// Set while running.
        public var deadline: Date?
        /// Set while paused.
        public var pausedRemaining: TimeInterval?
    }

    public private(set) var session: Session?

    public init() {}

    public var isActive: Bool { session != nil }
    public var isPaused: Bool { session?.pausedRemaining != nil }

    public func remaining(at now: Date) -> TimeInterval {
        guard let s = session else { return 0 }
        return max(0, s.pausedRemaining ?? s.deadline?.timeIntervalSince(now) ?? 0)
    }

    /// Fraction of the session still to go, from 1 down to 0.
    public func fractionRemaining(at now: Date) -> Double {
        guard let s = session, s.duration > 0 else { return 0 }
        return min(1, max(0, remaining(at: now) / s.duration))
    }

    /// Starts a session. Returns a record of any session it replaced.
    @discardableResult
    public mutating func start(_ phase: FocusPhase, minutes: Int, label: String = "", at now: Date) -> FocusRecord? {
        let replaced = cancel(at: now)
        let duration = TimeInterval(min(600, max(1, minutes)) * 60)
        session = Session(phase: phase, label: label, duration: duration, startedAt: now, deadline: now.addingTimeInterval(duration), pausedRemaining: nil)
        return replaced
    }

    public mutating func pause(at now: Date) {
        guard var s = session, let end = s.deadline, end > now else { return }
        s.pausedRemaining = end.timeIntervalSince(now)
        s.deadline = nil
        session = s
    }

    public mutating func resume(at now: Date) {
        guard var s = session, let left = s.pausedRemaining else { return }
        s.deadline = now.addingTimeInterval(left)
        s.pausedRemaining = nil
        session = s
    }

    public mutating func extend(minutes: Int) {
        guard var s = session, minutes > 0 else { return }
        let extra = TimeInterval(minutes * 60)
        s.duration += extra
        if let d = s.deadline { s.deadline = d.addingTimeInterval(extra) }
        if let p = s.pausedRemaining { s.pausedRemaining = p + extra }
        session = s
    }

    /// Ends the session early. Returns what was done, or nil if there was nothing to end.
    @discardableResult
    public mutating func cancel(at now: Date) -> FocusRecord? {
        guard let s = session else { return nil }
        let active = s.duration - remaining(at: now)
        session = nil
        return FocusRecord(phase: s.phase, label: s.label, startedAt: s.startedAt, endedAt: now, activeSeconds: active, completed: false)
    }

    /// Call regularly. Returns a record exactly once, when the session reaches its end.
    public mutating func finishIfDue(at now: Date) -> FocusRecord? {
        guard let s = session, let end = s.deadline, end <= now else { return nil }
        session = nil
        return FocusRecord(phase: s.phase, label: s.label, startedAt: s.startedAt, endedAt: end, activeSeconds: s.duration, completed: true)
    }

    /// Drops a session whose end passed while Pyro was not running. Nobody saw it finish,
    /// so it is not counted as completed.
    public mutating func discardIfStale(at now: Date) {
        if let end = session?.deadline, end <= now { session = nil }
    }
}
