import Foundation

/// A colouring for the dragon, earned by finishing focus sessions.
public enum DragonLook: String, CaseIterable, Identifiable, Codable, Sendable {
    case ember, moss, frost, amethyst, gold, shadow
    public var id: String { rawValue }

    public var title: String { rawValue.capitalized }

    /// Finished focus sessions needed.
    public var sessions: Int {
        switch self {
        case .ember: return 0
        case .moss: return 3
        case .frost: return 10
        case .amethyst: return 25
        case .gold: return 50
        case .shadow: return 100
        }
    }

    /// Hue turn in radians, colour strength and brightness.
    public var tint: (hue: Double, saturation: Double, brightness: Double) {
        switch self {
        case .ember: return (0, 1, 0)
        case .moss: return (1.75, 0.8, 0)
        case .frost: return (-2.75, 0.85, 0.06)
        case .amethyst: return (-1.45, 0.85, 0)
        case .gold: return (0.62, 1.15, 0.06)
        case .shadow: return (0, 0.12, -0.14)
        }
    }
}

public enum DragonEffect: String, CaseIterable, Identifiable, Codable, Sendable {
    case none, embers, snow, stars
    public var id: String { rawValue }
    public var title: String { self == .none ? "None" : rawValue.capitalized }
    public var sessions: Int { switch self { case .none: 0; case .embers: 5; case .snow: 15; case .stars: 35 } }
}

public struct DragonProgress: Equatable, Sendable {
    public let sessions: Int
    public init(sessions: Int) { self.sessions = sessions }

    public func has(_ look: DragonLook) -> Bool { sessions >= look.sessions }
    public func has(_ effect: DragonEffect) -> Bool { sessions >= effect.sessions }

    private static let steps: [(Int, String)] =
        (DragonLook.allCases.filter { $0.sessions > 0 }.map { ($0.sessions, "\($0.title) colours") }
         + DragonEffect.allCases.filter { $0.sessions > 0 }.map { ($0.sessions, "\($0.title) effect") }).sorted { $0.0 < $1.0 }

    /// What was earned by reaching exactly this many sessions.
    public var justUnlocked: String? { Self.steps.first { $0.0 == sessions }?.1 }

    public var next: (name: String, remaining: Int, fraction: Double)? {
        guard let i = Self.steps.firstIndex(where: { $0.0 > sessions }) else { return nil }
        let from = i > 0 ? Self.steps[i - 1].0 : 0, to = Self.steps[i].0
        return (Self.steps[i].1, to - sessions, Double(sessions - from) / Double(to - from))
    }
}

/// How the dragon feels, worked out from what actually happened.
public enum DragonMood: String, Sendable {
    case proud, cheerful, hopeful, sleepy

    public static func now(finishedToday: Int, streak: Int, hour: Int) -> DragonMood {
        if finishedToday >= 4 { return .proud }
        if finishedToday > 0 { return .cheerful }
        if hour >= 23 || hour < 6 { return .sleepy }
        return .hopeful
    }

    public var line: String {
        switch self {
        case .proud: return "Very proud of today."
        case .cheerful: return "In good spirits."
        case .hopeful: return "Hoping for a focus session."
        case .sleepy: return "Up past bedtime."
        }
    }

    public var greetings: [String] {
        switch self {
        case .proud: return ["What a day!", "You're on fire!", "Look at us go."]
        case .cheerful: return ["Nice work so far.", "Fire and focus!", "Rawr! Hello there."]
        case .hopeful: return ["Ready when you are.", "Shall we start something?", "Rawr! Hello there."]
        case .sleepy: return ["Shouldn't we be asleep?", "Yawn…", "One more, then bed."]
        }
    }
}
