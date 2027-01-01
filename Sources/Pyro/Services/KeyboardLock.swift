import AppKit
import ApplicationServices
import Carbon.HIToolbox
import Observation
import PyroCore

/// Blocks key presses while the keyboard is being wiped.
///
/// It always fails open: if macOS disables the tap, the timer runs out, the Mac sleeps, or Pyro quits
/// or crashes, the keyboard works again. Keys are never recorded, only counted for the on-screen feedback.
@MainActor @Observable
final class KeyboardLock {
    enum StartResult { case started, permissionRequired, unavailable, secureInput }

    private(set) var active = false
    private(set) var deadline: Date?
    private(set) var duration: TimeInterval = 60
    private(set) var blocked = 0
    /// How far along holding Escape is, from 0 to 1.
    private(set) var escapeProgress = 0.0
    @ObservationIgnored var onChange: (() -> Void)?

    @ObservationIgnored private var tap: CFMachPort?
    @ObservationIgnored private var source: CFRunLoopSource?
    @ObservationIgnored private var timeout: Timer?
    @ObservationIgnored private var holdTimer: Timer?
    @ObservationIgnored private var hold = HoldDetector(seconds: 3)
    /// Media, brightness and volume keys arrive as this undocumented but long-standing event type.
    private static let systemDefined: UInt32 = 14

    func start(seconds: TimeInterval = 60) -> StartResult {
        guard !active else { return .started }
        guard AXIsProcessTrusted() else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
            return .permissionRequired
        }
        // While a password field is focused macOS hides keys from every tap, so locking would not really work.
        if IsSecureEventInputEnabled() { return .secureInput }

        let types: [UInt32] = [CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue, CGEventType.flagsChanged.rawValue, Self.systemDefined]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << CGEventMask($1)) }
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let lock = Unmanaged<KeyboardLock>.fromOpaque(context).takeUnretainedValue()
            // The tap runs on the main run loop.
            let swallow = MainActor.assumeIsolated { lock.handle(type, event) }
            return swallow ? nil : Unmanaged.passUnretained(event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return .unavailable }
        guard let runSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0) else { CFMachPortInvalidate(port); return .unavailable }

        tap = port; source = runSource
        CFRunLoopAddSource(CFRunLoopGetMain(), runSource, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        duration = min(300, max(15, seconds))
        deadline = Date().addingTimeInterval(duration)
        blocked = 0; escapeProgress = 0; hold.release()
        let t = Timer(timeInterval: duration, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.stop() } }
        timeout = t
        RunLoop.main.add(t, forMode: .common)
        active = true
        onChange?()
        return .started
    }

    /// Returns true if the event should be thrown away.
    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { stop(); return false }
        guard active else { return false }
        if type.rawValue == Self.systemDefined {
            // Only media keys (subtype 8). Other system events share this type, including some mouse buttons.
            guard NSEvent(cgEvent: event)?.subtype.rawValue == 8 else { return false }
            blocked += 1
            return true
        }
        if event.getIntegerValueField(.keyboardEventKeycode) == Int64(kVK_Escape) {
            if type == .keyDown {
                let f = event.flags
                if f.contains(.maskControl), f.contains(.maskAlternate), f.contains(.maskShift) { stop(); return true }
                hold.press(at: Date()); watchHold()
            } else if type == .keyUp { endHold() }
        }
        if type == .keyDown, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { blocked += 1 }
        return true
    }

    private func watchHold() {
        guard holdTimer == nil else { return }
        let t = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.escapeProgress = self.hold.progress(at: Date())
                if self.hold.isHeld(at: Date()) { self.stop() }
            }
        }
        holdTimer = t
        RunLoop.main.add(t, forMode: .common)
    }

    private func endHold() { holdTimer?.invalidate(); holdTimer = nil; hold.release(); escapeProgress = 0 }

    func stop() {
        guard active else { return }
        active = false
        if let tap { CGEvent.tapEnable(tap: tap, enable: false); CFMachPortInvalidate(tap) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil; source = nil; deadline = nil
        timeout?.invalidate(); timeout = nil
        endHold()
        onChange?()
    }
}
