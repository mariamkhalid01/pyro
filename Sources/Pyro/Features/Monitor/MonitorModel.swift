import AppKit
import Observation
import PyroCore

/// Samples the system only while something on screen needs it.
@MainActor @Observable
final class MonitorModel {
    private(set) var samples: [SystemSample] = []
    private(set) var processes: [ProcessUsage] = []
    private(set) var apps: [AppUsage] = []
    private(set) var battery: BatteryInfo?
    private(set) var space = VolumeSpace.startup()
    var latest: SystemSample? { samples.last }

    static let interval: TimeInterval = 2
    @ObservationIgnored private var viewers: [String: Bool] = [:]
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private let worker = Worker()

    private actor Worker {
        let system = SystemSampler()
        let processes = ProcessSampler()
        func sample(_ withProcesses: Bool) -> (SystemSample, [ProcessUsage]?, BatteryInfo?) {
            (system.sample(), withProcesses ? processes.sample() : nil, SystemSampler.battery())
        }
    }

    /// - Parameter processes: also measure every process, which costs more.
    func watch(_ who: String, processes: Bool) { viewers[who] = processes; startIfNeeded() }

    func unwatch(_ who: String) {
        viewers[who] = nil
        if viewers.isEmpty { loop?.cancel(); loop = nil }
    }

    private func startIfNeeded() {
        guard loop == nil else { return }
        // A gap would draw as a misleading straight line, so start afresh.
        if let l = samples.last, Date().timeIntervalSince(l.date) > Self.interval * 3 { samples = [] }
        loop = Task { [weak self] in
            var first = true
            while !Task.isCancelled {
                guard let self else { return }
                let r = await worker.sample(viewers.values.contains(true))
                if Task.isCancelled { return }
                // The first reading has no rates yet, so it is not shown.
                if !first { samples = Array((samples + [r.0]).suffix(60)) }
                if let p = r.1, !first { processes = p; apps = ProcessSampler.apps(p) }
                if battery != r.2 { battery = r.2 }
                if samples.count % 15 == 0 { space = VolumeSpace.startup() }
                try? await Task.sleep(for: .seconds(first ? 0.6 : Self.interval))
                first = false
            }
        }
    }
}
