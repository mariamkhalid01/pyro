import Foundation
import PyroCore

/// Every preference key in one place. Views use the same keys through `@AppStorage`.
enum Prefs {
    enum Key {
        static let focusMinutes = "focusMinutes"
        static let breakMinutes = "breakMinutes"
        static let longBreakMinutes = "longBreakMinutes"
        static let longBreakEvery = "longBreakEvery"
        static let autoStartBreaks = "autoStartBreaks"
        static let focusSound = "focusSound"
        static let breakReminderMinutes = "breakReminderMinutes"
        static let companionHidden = "dino.hidden"
        static let lockSeconds = "lockSeconds"
        static let dragonName = "dragonName"
        static let dragonLook = "dragonLook"
        static let dragonEffect = "dragonEffect"
        static let dragonSize = "dragonSize"
        static let dragonLively = "dragonLively"
        static let dragonOnTop = "dragonOnTop"
        /// Whether the app takes on the colours of the dragon on duty.
        static let lairFollowsDragon = "lairFollowsDragon"
        static let appearance = "appearance"
        static let onboarded = "onboarded"
    }

    private static var d: UserDefaults { .standard }

    static func registerDefaults() {
        d.register(defaults: [
            Key.focusMinutes: 25, Key.breakMinutes: 5, Key.longBreakMinutes: 15,
            Key.longBreakEvery: 4, Key.autoStartBreaks: false, Key.focusSound: true,
            Key.companionHidden: false, Key.lockSeconds: 60,
            Key.dragonName: "Pyro", Key.dragonSize: 1.0, Key.dragonLively: true, Key.dragonOnTop: true,
            Key.lairFollowsDragon: true,
        ])
    }

    static var focusMinutes: Int { max(1, d.integer(forKey: Key.focusMinutes)) }
    static var breakMinutes: Int { max(1, d.integer(forKey: Key.breakMinutes)) }
    static var longBreakMinutes: Int { max(1, d.integer(forKey: Key.longBreakMinutes)) }
    static var longBreakEvery: Int { max(2, d.integer(forKey: Key.longBreakEvery)) }
    static var autoStartBreaks: Bool { d.bool(forKey: Key.autoStartBreaks) }
    static var focusSound: Bool { d.bool(forKey: Key.focusSound) }
    /// Zero means off.
    static var breakReminderMinutes: Int { max(0, d.integer(forKey: Key.breakReminderMinutes)) }
    static var lockSeconds: Int { d.integer(forKey: Key.lockSeconds) }
    static var dragonLook: DragonLook { d.string(forKey: Key.dragonLook).flatMap(DragonLook.init) ?? .ember }
    static var dragonEffect: DragonEffect { d.string(forKey: Key.dragonEffect).flatMap(DragonEffect.init) ?? .none }
    static var dragonSize: Double { min(2, max(0.5, d.double(forKey: Key.dragonSize))) }
    static var dragonLively: Bool { d.bool(forKey: Key.dragonLively) }
    static var lairFollowsDragon: Bool { d.bool(forKey: Key.lairFollowsDragon) }
    static var dragonOnTop: Bool { d.bool(forKey: Key.dragonOnTop) }
    static var companionHidden: Bool {
        get { d.bool(forKey: Key.companionHidden) }
        set { d.set(newValue, forKey: Key.companionHidden) }
    }
}
