import Foundation
import IOKit.pwr_mgt
import Observation

/// Stops the Mac sleeping for a while, using the same system request as `caffeinate`.
@MainActor @Observable
final class KeepAwake {
    private(set) var until: Date?
    private(set) var active = false
    @ObservationIgnored private var assertion: IOPMAssertionID = 0
    @ObservationIgnored private var timer: Timer?

    /// - Parameter minutes: nil means until turned off.
    func start(minutes: Int?) {
        stop()
        let ok = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), "Pyro is keeping this Mac awake" as CFString, &assertion)
        guard ok == kIOReturnSuccess else { Dialog.inform("Could not keep the Mac awake", "macOS refused the request."); return }
        active = true
        guard let minutes else { return }
        until = Date().addingTimeInterval(Double(minutes) * 60)
        timer = Timer.scheduledTimer(withTimeInterval: Double(minutes) * 60, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.stop() } }
    }

    func stop() {
        timer?.invalidate(); timer = nil
        if active { IOPMAssertionRelease(assertion) }
        active = false; until = nil
    }

    var status: String { !active ? "Off" : until.map { "Until \($0.formatted(date: .omitted, time: .shortened))" } ?? "Until you turn it off" }
}
