import Foundation

/// Something for Pyro to wear, earned by finishing focus sessions.
public enum Accessory: String, CaseIterable, Identifiable, Codable, Sendable {
    case scarf, sprout, glasses, bowTie, wizardHat, sunglasses, crown, amulet
    public var id: String { rawValue }

    /// Where it goes. Pyro wears one thing in each place, so a hat, glasses and a scarf all go together.
    public enum Place: String, CaseIterable, Sendable { case head, eyes, neck }

    public var place: Place {
        switch self {
        case .sprout, .wizardHat, .crown: return .head
        case .glasses, .sunglasses: return .eyes
        case .scarf, .bowTie, .amulet: return .neck
        }
    }

    /// Finished focus sessions needed.
    public var sessions: Int {
        switch self {
        case .scarf: return 1
        case .sprout: return 3
        case .glasses: return 6
        case .bowTie: return 10
        case .wizardHat: return 18
        case .sunglasses: return 25
        case .crown: return 50
        case .amulet: return 100
        }
    }

    public var title: String {
        switch self {
        case .scarf: return "Woolly scarf"
        case .sprout: return "Lucky sprout"
        case .glasses: return "Reading glasses"
        case .bowTie: return "Bow tie"
        case .wizardHat: return "Wizard hat"
        case .sunglasses: return "Sunglasses"
        case .crown: return "Golden crown"
        case .amulet: return "Moonstone amulet"
        }
    }

    public var detail: String {
        switch self {
        case .scarf: return "Warm, though a dragon hardly needs it."
        case .sprout: return "It grew there overnight. He waters it."
        case .glasses: return "For the small print in very large books."
        case .bowTie: return "For meetings, and for feeling ready for them."
        case .wizardHat: return "Helps with thinking. Possibly magic."
        case .sunglasses: return "For looking at his own fire."
        case .crown: return "For fifty finished sessions, and a little pride."
        case .amulet: return "Moonlight set in silver, for a hundred sessions."
        }
    }

    /// What Pyro says when you put it on him.
    public var line: String {
        switch self {
        case .scarf: return "Cosy! Is this for me?"
        case .sprout: return "Careful, it's still growing."
        case .glasses: return "Oh! Everything has edges."
        case .bowTie: return "I feel very official."
        case .wizardHat: return "I know at least one spell."
        case .sunglasses: return "Too bright in here. It's me."
        case .crown: return "You may begin."
        case .amulet: return "It hums when you work."
        }
    }
}

/// What Pyro says.
public enum PyroVoice {
    public static let sayings = ["Ready! What are we doing?", "I lit the kettle. And a curtain.", "Again! Again!", "Have you had some water?", "One thing at a time."]
    public static let focusLine = "Yes! Let's go!"
    public static let finishLine = "We did it! Again?"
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

    public func has(_ item: Accessory) -> Bool { sessions >= item.sessions }
    public func has(_ effect: DragonEffect) -> Bool { sessions >= effect.sessions }

    /// The accessory that arrives on exactly this many sessions.
    public var earned: Accessory? { Accessory.allCases.first { $0.sessions == sessions } }
    public var earnedEffect: DragonEffect? { DragonEffect.allCases.first { $0.sessions > 0 && $0.sessions == sessions } }

    public var wardrobe: [Accessory] { Accessory.allCases.filter(has) }
    public var next: Accessory? { Accessory.allCases.first { !has($0) } }

    /// How close an accessory is, counted from the one before it, from 0 to 1.
    public func nearness(_ item: Accessory) -> Double {
        guard !has(item) else { return 1 }
        let from = Accessory.allCases.last { $0.sessions < item.sessions }?.sessions ?? 0
        return max(0, Double(sessions - from) / Double(item.sessions - from))
    }
    public func remaining(_ item: Accessory) -> Int { max(0, item.sessions - sessions) }
}

/// Rewards are kept apart from the focus history, so clearing one never takes away the other.
public struct DragonRecord: Codable, Equatable, Sendable {
    /// Finished sessions that were cleared out of the history but still count.
    public var carried = 0
    /// What Pyro has on. Never more than one thing in each place.
    public private(set) var worn: Set<Accessory> = []
    /// Accessories you have already been shown.
    public private(set) var seen: Set<Accessory> = []
    /// Treasure found so far. Kept here so that clearing a history never loses any.
    public private(set) var treasure: Set<Treasure> = []
    public init() {}

    /// Anything missing or unknown is skipped, so a file from another version of Pyro never costs anyone their progress.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func names(_ key: CodingKeys) -> [String] { (try? c.decodeIfPresent([String].self, forKey: key)) ?? [] }
        carried = max(0, (try? c.decodeIfPresent(Int.self, forKey: .carried)) ?? 0)
        names(.worn).compactMap(Accessory.init).forEach { putOn($0) }
        seen = Set(names(.seen).compactMap(Accessory.init))
        treasure = Set(names(.treasure).compactMap(Treasure.init))
    }

    /// Puts something on, and takes off whatever was in the same place.
    public mutating func putOn(_ item: Accessory) { worn = worn.filter { $0.place != item.place }; worn.insert(item); seen.insert(item) }
    public mutating func takeOff(_ item: Accessory) { worn.remove(item) }

    /// Returns true if any of these are new.
    public mutating func keep(_ found: Set<Treasure>) -> Bool {
        let before = treasure
        treasure.formUnion(found)
        return treasure != before
    }

    public func progress(history: Int) -> DragonProgress { DragonProgress(sessions: carried + history) }
    /// Earned, but not looked at yet.
    public func new(history: Int) -> [Accessory] { progress(history: history).wardrobe.filter { !seen.contains($0) } }
    public mutating func see(history: Int) { seen.formUnion(progress(history: history).wardrobe) }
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
