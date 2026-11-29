import AppKit
import CoreGraphics
import ApplicationServices

// Session-only interception. No key logging, storage or background listener when unlocked.
final class KeyboardLock {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var timeout: Timer?
    private(set) var deadline: Date?
    var onChange: (() -> Void)?
    var active: Bool { tap != nil }
    enum StartResult { case started, permissionRequired, unavailable }

    func start() -> StartResult {
        guard !active else { return .started }
        guard AXIsProcessTrusted() else {
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
            return .permissionRequired
        }
        let mask = (CGEventMask(1) << CGEventType.keyDown.rawValue) | (CGEventMask(1) << CGEventType.keyUp.rawValue) | (CGEventMask(1) << CGEventType.flagsChanged.rawValue)
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, context in
            guard let context = context else { return Unmanaged.passUnretained(event) }
            let lock = Unmanaged<KeyboardLock>.fromOpaque(context).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                // Fail open, rather than silently losing the safety shortcut.
                lock.stop()
                return Unmanaged.passUnretained(event)
            }
            guard lock.active else { return Unmanaged.passUnretained(event) }
            if type == .keyDown && event.getIntegerValueField(.keyboardEventKeycode) == 53 && event.flags.contains(.maskControl) && event.flags.contains(.maskAlternate) && event.flags.contains(.maskShift) {
                lock.stop()
                return nil
            }
            return nil
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return .unavailable }
        guard let runSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0) else { CFMachPortInvalidate(port); return .unavailable }
        tap = port; source = runSource
        CFRunLoopAddSource(CFRunLoopGetMain(), runSource, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        deadline = Date().addingTimeInterval(60)
        let timer = Timer(timeInterval: 60, repeats: false) { [weak self] _ in self?.stop() }
        timeout = timer; RunLoop.main.add(timer, forMode: .common)
        onChange?()
        return .started
    }
    func stop() {
        guard active else { return }
        if let tap = tap { CGEvent.tapEnable(tap: tap, enable: false); CFMachPortInvalidate(tap) }
        if let source = source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil; source = nil; timeout?.invalidate(); timeout = nil; deadline = nil
        onChange?()
    }
    deinit { onChange = nil; stop() }
}
