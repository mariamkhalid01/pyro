import AppKit
import Observation
import PyroCore

/// Decides when a celebration starts. It waits for a good moment: nobody focusing, nobody away, nothing locked.
@MainActor @Observable
final class Celebrations {
    var birthday: BirthdayPlan { didSet { if birthday != oldValue { store.save(birthday); wait(10) } } }
    private(set) var playing = false
    @ObservationIgnored private let store = JSONStore<BirthdayPlan>(name: "birthday")
    @ObservationIgnored private var overlay: CelebrationOverlay?
    @ObservationIgnored private var retry: Timer?
    @ObservationIgnored private var active = false
    /// True while something on screen should not be interrupted.
    @ObservationIgnored var busy: () -> Bool = { false }

    init() { birthday = store.load() ?? BirthdayPlan() }

    /// Called once the app is ready. Midnight, waking up, a new clock and a new time zone all lead to `check`.
    func activate() {
        active = true
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { TimeZone.ReferenceType.resetSystemTimeZone(); self?.check() }
            }
        }
        // Let the dragon land first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in self?.check() }
    }

    func check() {
        retry?.invalidate(); retry = nil
        guard active, !playing, birthday.isDue(at: Date()) else { return }
        guard !busy(), Self.someoneIsHere else {
            // Only ever runs on the day itself, until the moment is right.
            wait(30)
            return
        }
        if play(birthday.celebration) { birthday.markCelebrated(at: Date()) }
    }

    /// Looks again in a little while. Also gives people time to finish choosing a date in Settings.
    private func wait(_ seconds: TimeInterval) {
        retry?.invalidate()
        let t = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
        t.tolerance = seconds / 4; retry = t
        RunLoop.main.add(t, forMode: .common)
    }

    /// Shows it now, whatever the date. Does not count as this year's.
    func replay() { _ = play(birthday.celebration) }

    func stop() { overlay?.finish() }

    private func play(_ c: Celebration) -> Bool {
        guard !playing, let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else { return false }
        playing = true
        overlay = CelebrationOverlay(c, look: Prefs.dragonLook, on: screen) { [weak self] in self?.playing = false; self?.overlay = nil }
        return true
    }

    private static var someoneIsHere: Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        if session?["CGSSessionScreenIsLocked"] as? Bool == true { return false }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) < 120
    }
}
