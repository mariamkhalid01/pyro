import AppKit
import PyroCore

/// A gentle nudge after a long stretch at the Mac. Off until switched on.
@MainActor
final class BreakReminder {
    private var tracker = BreakTracker()
    private var timer: Timer?
    private let busy: () -> Bool
    private let remind: () -> Void

    /// - Parameter busy: true while a focus session runs, since those bring their own breaks.
    init(busy: @escaping () -> Bool, remind: @escaping () -> Void) { self.busy = busy; self.remind = remind }

    func applyPreferences() {
        timer?.invalidate(); timer = nil; tracker.reset()
        guard Prefs.breakReminderMinutes > 0 else { return }
        let t = Timer(timeInterval: 30, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
        t.tolerance = 10
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }

    private func check() {
        guard !busy(), let any = CGEventType(rawValue: ~0) else { tracker.reset(); return }
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
        if tracker.update(now: Date(), idle: idle, every: TimeInterval(Prefs.breakReminderMinutes * 60)) { remind() }
    }
}
