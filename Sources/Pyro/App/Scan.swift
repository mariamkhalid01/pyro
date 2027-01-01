import Foundation
import Observation

/// Runs one long job off the main thread, with progress and a working Stop button.
@MainActor @Observable
final class Scan<Value: Sendable> {
    enum State { case idle, running, done(Value), failed(String) }

    private(set) var state: State = .idle
    private(set) var detail = ""
    @ObservationIgnored private var task: Task<Void, Never>?
    /// Called when a run finishes with a result, whichever page is open.
    @ObservationIgnored var onDone: ((Value) -> Void)?

    var isRunning: Bool { if case .running = state { return true }; return false }
    var value: Value? { if case .done(let v) = state { return v }; return nil }

    /// - Parameter work: returns nil when it stopped early.
    func run(_ work: @escaping @Sendable (_ report: @escaping @Sendable (String) -> Void) throws -> Value?) {
        task?.cancel()
        let previous = state
        state = .running
        detail = ""
        let throttle = Throttle()
        let job = Task.detached(priority: .userInitiated) { () -> Result<Value?, Error> in
            Result {
                try work { text in
                    guard throttle.ready() else { return }
                    Task { @MainActor [weak self] in self?.detail = text }
                }
            }
        }
        task = Task { [weak self] in
            let result = await withTaskCancellationHandler { await job.value } onCancel: { job.cancel() }
            guard let self, !Task.isCancelled else { return }
            switch result {
            case .success(let value?): state = .done(value); onDone?(value)
            case .success(nil): state = .idle
            case .failure(let error): state = .failed(error.localizedDescription)
            }
        }
        stopped = previous
    }

    /// Stops and goes back to what was on screen before.
    func cancel() {
        task?.cancel()
        if isRunning { state = stopped; if isRunning { state = .idle } }
    }

    func update(_ value: Value) { state = .done(value) }
    func reset() { task?.cancel(); state = .idle }

    @ObservationIgnored private var stopped: State = .idle
}

/// Lets progress through about ten times a second, so reporting never slows the work.
private final class Throttle: @unchecked Sendable {
    private let lock = NSLock()
    private var next = Date.distantPast
    func ready() -> Bool {
        lock.lock(); defer { lock.unlock() }
        let now = Date()
        guard now >= next else { return false }
        next = now.addingTimeInterval(0.1)
        return true
    }
}
