import Foundation

/// One of the six dragons, hatched by finishing focus sessions.
public enum DragonLook: String, CaseIterable, Identifiable, Codable, Sendable {
    case ember, moss, frost, amethyst, gold, shadow
    public var id: String { rawValue }

    /// The first dragon is Pyro. It is still saved as "ember", so records made before the name changed keep working.
    public var title: String { self == .ember ? "Pyro" : rawValue.capitalized }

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

    /// A few words on who this is.
    public var epithet: String {
        switch self {
        case .ember: return "The eager one"
        case .moss: return "The gentle one"
        case .frost: return "The precise one"
        case .amethyst: return "The dreamer"
        case .gold: return "The proud one"
        case .shadow: return "The quiet one"
        }
    }

    public var story: String {
        switch self {
        case .ember: return "First out of the shell and first to every job. Hops when excited, which is always."
        case .moss: return "Naps in sunny spots, grows a leaf for every kindness, and has never once hurried."
        case .frost: return "Keeps a tidy cave and a tidier schedule. Shivers with joy at an empty inbox."
        case .amethyst: return "Floats a little when nobody is looking. Collects crystals and half-finished ideas."
        case .gold: return "Wears the crown to breakfast. Believes every finished task deserves a fanfare."
        case .shadow: return "Arrives without a sound and stays up late with you. The rarest company there is."
        }
    }

    /// What you can tell about the egg from outside.
    public var eggHint: String {
        switch self {
        case .ember: return "Warm to the touch."
        case .moss: return "There is a leaf growing out of it."
        case .frost: return "The nest around it has frozen."
        case .amethyst: return "It hums, and it will not stay on the ground."
        case .gold: return "Something inside is tapping out a fanfare."
        case .shadow: return "You cannot remember putting it here."
        }
    }

    /// Things only this dragon says when you click it.
    public var sayings: [String] {
        switch self {
        case .ember: return ["Ready! What are we doing?", "I lit the kettle. And a curtain.", "Again! Again!"]
        case .moss: return ["No rush.", "Have you had some water?", "I grew this leaf for you."]
        case .frost: return ["Everything is in order.", "One thing at a time.", "Cool head, warm heart."]
        case .amethyst: return ["I had the strangest idea.", "Was I floating again?", "Look how the light bends."]
        case .gold: return ["You may begin.", "Splendid, as expected.", "Do mind the crown."]
        case .shadow: return ["…", "I was here the whole time.", "Quiet is good."]
        }
    }

    public var focusLine: String {
        switch self {
        case .ember: return "Yes! Let's go!"
        case .moss: return "Slow and steady."
        case .frost: return "Timer set. Begin."
        case .amethyst: return "Off we drift."
        case .gold: return "Make it glorious."
        case .shadow: return "I'll keep watch."
        }
    }

    public var finishLine: String {
        switch self {
        case .ember: return "We did it! Again?"
        case .moss: return "Lovely work. Stretch those wings."
        case .frost: return "Exactly on time."
        case .amethyst: return "Back already? That was beautiful."
        case .gold: return "Sound the trumpets!"
        case .shadow: return "Well done."
        }
    }

    public var hatchLine: String {
        switch self {
        case .ember: return "Hello! Hello! Hello!"
        case .moss: return "Oh. Hello there."
        case .frost: return "You are right on schedule."
        case .amethyst: return "I dreamt about you."
        case .gold: return "You may applaud."
        case .shadow: return "You found me."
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

    /// The dragon that hatches on exactly this many sessions.
    public var hatched: DragonLook? { DragonLook.allCases.first { $0.sessions > 0 && $0.sessions == sessions } }
    public var earnedEffect: DragonEffect? { DragonEffect.allCases.first { $0.sessions > 0 && $0.sessions == sessions } }

    public var unlocked: [DragonLook] { DragonLook.allCases.filter(has) }
    public var nextDragon: DragonLook? { DragonLook.allCases.first { !has($0) } }

    /// How far the egg has come since the dragon before it hatched, from 0 to 1.
    public func growth(_ look: DragonLook) -> Double {
        let all = DragonLook.allCases
        guard !has(look), let i = all.firstIndex(of: look), i > 0 else { return 1 }
        let from = all[i - 1].sessions
        return max(0, Double(sessions - from) / Double(look.sessions - from))
    }
    public func remaining(_ look: DragonLook) -> Int { max(0, look.sessions - sessions) }
}

/// Unlocks are kept apart from the focus history, so clearing one never takes away the other.
public struct DragonRecord: Codable, Equatable, Sendable {
    /// Finished sessions that were cleared out of the history but still count.
    public var carried = 0
    /// Dragons whose hatching has been watched.
    public var met: Set<DragonLook> = [.ember]
    /// Treasure found so far. Kept here so that clearing a history never loses any. Missing in files from before it existed.
    public private(set) var treasure: Set<Treasure>?
    public init() {}

    /// Returns true if any of these are new.
    public mutating func keep(_ found: Set<Treasure>) -> Bool {
        let all = (treasure ?? []).union(found)
        defer { treasure = all }
        return all != treasure
    }

    public func progress(history: Int) -> DragonProgress { DragonProgress(sessions: carried + history) }
    public func waiting(history: Int) -> [DragonLook] { progress(history: history).unlocked.filter { !met.contains($0) } }

    /// For people who already had dragons before hatching existed: they have met them.
    public static func upgrading(history: Int) -> DragonRecord {
        var r = DragonRecord(); r.met.formUnion(DragonProgress(sessions: history).unlocked); return r
    }
}

/// Small keepsakes worked out from what already happened. Nothing is ever taken back for missing a day.
public enum Treasure: String, Codable, CaseIterable, Identifiable, Sendable {
    case firstFlame, earlyWings, nightWatch, deepDive, fullHoard, steadyFire, tenHours, cleanCave
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .firstFlame: return "First flame"
        case .earlyWings: return "Early wings"
        case .nightWatch: return "Night watch"
        case .deepDive: return "Deep dive"
        case .fullHoard: return "Full hoard"
        case .steadyFire: return "Steady fire"
        case .tenHours: return "Ten hours"
        case .cleanCave: return "Clean cave"
        }
    }
    public var detail: String {
        switch self {
        case .firstFlame: return "Finish a focus session."
        case .earlyWings: return "Finish one before 8 in the morning."
        case .nightWatch: return "Finish one after 10 at night."
        case .deepDive: return "Focus for an hour in one session."
        case .fullHoard: return "Finish four in one day."
        case .steadyFire: return "Finish one on seven days in a row."
        case .tenHours: return "Focus for ten hours in all."
        case .cleanCave: return "Clear something out with a cleaner."
        }
    }

    public static func earned(_ records: [FocusRecord], cleaned: Bool, calendar: Calendar = .current) -> Set<Treasure> {
        let done = records.filter { $0.phase == .focus && $0.completed }
        var out: Set<Treasure> = cleaned ? [.cleanCave] : []
        guard !done.isEmpty else { return out }
        out.insert(.firstFlame)
        for r in done {
            let hour = calendar.component(.hour, from: r.endedAt)
            if (4..<8).contains(hour) { out.insert(.earlyWings) }
            if hour >= 22 || hour < 4 { out.insert(.nightWatch) }
            if r.activeSeconds >= 3600 { out.insert(.deepDive) }
        }
        let days = Dictionary(grouping: done) { calendar.startOfDay(for: $0.endedAt) }
        if days.values.contains(where: { $0.count >= 4 }) { out.insert(.fullHoard) }
        var run = 0, last: Date?
        for day in days.keys.sorted() {
            run = last.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) } == day ? run + 1 : 1
            if run >= 7 { out.insert(.steadyFire) }
            last = day
        }
        if done.reduce(0, { $0 + $1.activeSeconds }) >= 36_000 { out.insert(.tenHours) }
        return out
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
