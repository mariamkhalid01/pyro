import AppKit
import Observation
import PyroCore

/// Runs the focus engine against the real clock, saves it, and tells the rest of the app.
@MainActor @Observable
final class FocusController {
    private(set) var engine: FocusEngine
    private(set) var records: [FocusRecord]
    /// Moves once a second while a session runs, so views that read it refresh.
    private(set) var now = Date()

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored var onFinish: ((FocusRecord) -> Void)?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let engineStore = JSONStore<FocusEngine>(name: "focus-session")
    @ObservationIgnored private let recordStore = JSONStore<[FocusRecord]>(name: "focus-history")

    init() {
        var saved = engineStore.load() ?? FocusEngine()
        saved.discardIfStale(at: Date())
        engine = saved
        records = recordStore.load() ?? []
        schedule()
    }

    var isActive: Bool { engine.isActive }
    var isPaused: Bool { engine.isPaused }
    var phase: FocusPhase { engine.session?.phase ?? .focus }
    var label: String { engine.session?.label ?? "" }
    var fractionRemaining: Double { engine.fractionRemaining(at: now) }
    var display: String { Self.clock(engine.remaining(at: now)) }
    var stats: FocusStats { FocusStats(records) }
    var completedToday: Int { stats.completed(on: now) }

    static func clock(_ seconds: TimeInterval) -> String {
        let s = Int(seconds.rounded(.up))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)
    }

    /// The break to offer next: a long one after every few completed sessions.
    var nextBreak: FocusPhase {
        let done = completedToday
        return done > 0 && done % Prefs.longBreakEvery == 0 ? .longRest : .rest
    }

    func defaultMinutes(_ phase: FocusPhase) -> Int {
        switch phase {
        case .focus: return Prefs.focusMinutes
        case .rest: return Prefs.breakMinutes
        case .longRest: return Prefs.longBreakMinutes
        }
    }

    func start(_ phase: FocusPhase, minutes: Int? = nil, label: String = "") {
        now = Date()
        record(engine.start(phase, minutes: minutes ?? defaultMinutes(phase), label: label, at: now))
        changed()
    }

    func togglePause() {
        now = Date()
        if engine.isPaused { engine.resume(at: now) } else { engine.pause(at: now) }
        changed()
    }

    func extend(minutes: Int) { engine.extend(minutes: minutes); changed() }

    func cancel() { now = Date(); record(engine.cancel(at: now)); changed() }

    func clearHistory() { records = []; recordStore.save(records); onChange?() }

    /// Quitting pauses the session so the next launch picks up where it stopped.
    func suspendForQuit() {
        engine.pause(at: Date())
        engineStore.save(engine)
        timer?.invalidate()
    }

    func tick() {
        now = Date()
        if let done = engine.finishIfDue(at: now) {
            record(done)
            changed()
            onFinish?(done)
        } else {
            onChange?()
            schedule()
        }
    }

    private func record(_ r: FocusRecord?) {
        // Sessions under a minute are almost always a misclick.
        guard let r, r.completed || r.activeSeconds >= 60 else { return }
        records.append(r)
        recordStore.save(records)
    }

    private func changed() {
        engineStore.save(engine)
        onChange?()
        schedule()
    }

    private func schedule() {
        timer?.invalidate(); timer = nil
        guard engine.isActive, !engine.isPaused else { return }
        // Land just after each whole second so the clock never skips one.
        let left = engine.remaining(at: Date())
        let wait = max(0.02, left - left.rounded(.down) + 0.01)
        let t = Timer(timeInterval: min(1, wait), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        t.tolerance = 0.05
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }
}
