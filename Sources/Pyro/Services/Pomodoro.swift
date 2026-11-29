import Foundation

final class Pomodoro {
    enum Phase: String { case focus = "Focus", rest = "Break" }
    private(set) var phase: Phase = .focus
    private(set) var deadline: Date?
    private(set) var paused: TimeInterval?
    private var timer: Timer?
    private var duration: TimeInterval = 1
    var progress: Double { min(1, max(0, (deadline?.timeIntervalSinceNow ?? paused ?? 0) / duration)) }
    var onChange: (() -> Void)?
    var onFinish: ((Phase) -> Void)?
    var visible = true { didSet { schedule() } }
    var focusMinutes: Int { get { max(1, UserDefaults.standard.object(forKey: "focusMinutes") as? Int ?? 25) } set { UserDefaults.standard.set(newValue, forKey: "focusMinutes") } }
    var breakMinutes: Int { get { max(1, UserDefaults.standard.object(forKey: "breakMinutes") as? Int ?? 5) } set { UserDefaults.standard.set(newValue, forKey: "breakMinutes") } }
    var active: Bool { deadline != nil || paused != nil }
    var remaining: Int { max(0, Int(ceil(deadline?.timeIntervalSinceNow ?? paused ?? 0))) }
    var display: String { String(format: "%02d:%02d", remaining / 60, remaining % 60) }
    var count: Int { Calendar.current.isDateInToday(UserDefaults.standard.object(forKey: "focusDay") as? Date ?? .distantPast) ? UserDefaults.standard.integer(forKey: "focusCount") : 0 }
    func start(_ value: Phase) { phase = value; paused = nil; duration = Double(value == .focus ? focusMinutes : breakMinutes) * 60; deadline = Date().addingTimeInterval(duration); refresh() }
    func pauseResume() { if let end = deadline { if end <= Date() { refresh(); return }; paused = end.timeIntervalSinceNow; deadline = nil } else if let p = paused { deadline = Date().addingTimeInterval(p); paused = nil }; refresh() }
    func cancel() { deadline = nil; paused = nil; refresh() }
    func refresh() {
        if let end = deadline, end <= Date() {
            deadline = nil; paused = nil
            if phase == .focus { let next = count + 1; UserDefaults.standard.set(Date(), forKey: "focusDay"); UserDefaults.standard.set(next, forKey: "focusCount") }
            onFinish?(phase)
        }
        onChange?(); schedule()
    }
    private func schedule() {
        timer?.invalidate(); timer = nil
        guard let end = deadline else { return }
        let delay = max(0.01, min(end.timeIntervalSinceNow, visible ? 1 : end.timeIntervalSinceNow))
        let t = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.refresh() }
        t.tolerance = visible ? 0.1 : 0.2
        timer = t; RunLoop.main.add(t, forMode: .common)
    }
    deinit { timer?.invalidate() }
}
