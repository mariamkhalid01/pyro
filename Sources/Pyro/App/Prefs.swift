import Foundation

/// Every preference key in one place. Views use the same keys through `@AppStorage`.
enum Prefs {
    enum Key {
        static let focusMinutes = "focusMinutes"
        static let breakMinutes = "breakMinutes"
        static let longBreakMinutes = "longBreakMinutes"
        static let longBreakEvery = "longBreakEvery"
        static let autoStartBreaks = "autoStartBreaks"
        static let focusSound = "focusSound"
        static let companionHidden = "dino.hidden"
        static let lockSeconds = "lockSeconds"
        static let appearance = "appearance"
        static let onboarded = "onboarded"
    }

    private static var d: UserDefaults { .standard }

    static func registerDefaults() {
        d.register(defaults: [
            Key.focusMinutes: 25, Key.breakMinutes: 5, Key.longBreakMinutes: 15,
            Key.longBreakEvery: 4, Key.autoStartBreaks: false, Key.focusSound: true,
            Key.companionHidden: false, Key.lockSeconds: 60,
        ])
    }

    static var focusMinutes: Int { max(1, d.integer(forKey: Key.focusMinutes)) }
    static var breakMinutes: Int { max(1, d.integer(forKey: Key.breakMinutes)) }
    static var longBreakMinutes: Int { max(1, d.integer(forKey: Key.longBreakMinutes)) }
    static var longBreakEvery: Int { max(2, d.integer(forKey: Key.longBreakEvery)) }
    static var autoStartBreaks: Bool { d.bool(forKey: Key.autoStartBreaks) }
    static var focusSound: Bool { d.bool(forKey: Key.focusSound) }
    static var lockSeconds: Int { d.integer(forKey: Key.lockSeconds) }
    static var companionHidden: Bool {
        get { d.bool(forKey: Key.companionHidden) }
        set { d.set(newValue, forKey: Key.companionHidden) }
    }
}
