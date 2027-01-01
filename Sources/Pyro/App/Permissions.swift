import AppKit
import ApplicationServices
import Observation
import PyroCore
import ServiceManagement

/// What macOS currently lets Pyro do. Nothing here is required to use the app.
@MainActor @Observable
final class Permissions {
    private(set) var accessibility = false
    private(set) var fullDisk = false
    private(set) var screen = false
    private(set) var opensAtLogin = false

    init() { refresh() }

    func refresh() {
        accessibility = AXIsProcessTrusted()
        screen = CGPreflightScreenCaptureAccess()
        fullDisk = Self.canReadProtectedFiles()
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// There is no API for this. Opening a file only Full Disk Access unlocks is the usual test.
    private static func canReadProtectedFiles() -> Bool {
        let path = NSHomeDirectory() + "/Library/Application Support/com.apple.TCC/TCC.db"
        let fd = open(path, O_RDONLY)
        guard fd >= 0 else { return false }
        close(fd)
        return true
    }

    func askForAccessibility() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    func setOpensAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            Dialog.inform("Could not change the login setting", error.localizedDescription)
        }
        refresh()
    }
}

enum SystemSettings: String {
    case accessibility = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    case fullDisk = "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    case screenRecording = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
    case loginItems = "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"
    case storage = "x-apple.systempreferences:com.apple.settings.Storage"
    case battery = "x-apple.systempreferences:com.apple.Battery-Settings.extension"
    case displays = "x-apple.systempreferences:com.apple.Displays-Settings.extension"
    case network = "x-apple.systempreferences:com.apple.Network-Settings.extension"
    case notifications = "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
    case keyboard = "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"

    func open() { if let url = URL(string: rawValue) { NSWorkspace.shared.open(url) } }
}
