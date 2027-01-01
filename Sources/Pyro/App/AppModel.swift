import AppKit
import Observation
import PyroCore

/// The app's shared state. Views reach features through here.
@MainActor @Observable
final class AppModel {
    let focus = FocusController()
    let permissions = Permissions()
    let cleanup = Cleanup()
    let monitor = MonitorModel()
    let junk = JunkModel()
    let storage = StorageModel()
    let largeFiles = LargeFilesModel()
    let duplicates = DuplicatesModel()
    let uninstaller = UninstallerModel()
    let startup = StartupModel()
    @ObservationIgnored let lock = KeyboardLock()
    @ObservationIgnored let companion: CompanionController

    var section: AppSection = .home
    var companionVisible = !Prefs.companionHidden
    private(set) var keyboardLocked = false

    @ObservationIgnored var openWindow: (() -> Void)?
    @ObservationIgnored var openSettings: (() -> Void)?

    init() {
        companion = CompanionController(focus: focus, lock: lock)
        lock.onChange = { [unowned self] in
            keyboardLocked = lock.active
            companion.lockChanged()
        }
        focus.onChange = { [unowned self] in companion.focusChanged() }
        focus.onFinish = { [unowned self] in finished($0) }
    }

    func show(_ section: AppSection) { self.section = section; openWindow?() }

    // MARK: Focus

    func startFocus(_ phase: FocusPhase, minutes: Int? = nil, label: String = "") {
        focus.start(phase, minutes: minutes, label: label)
        companion.focusStarted()
    }

    private func finished(_ record: FocusRecord) {
        if Prefs.focusSound { NSSound(named: "Glass")?.play() }
        let wasFocus = record.phase == .focus
        companion.celebrate(wasFocus ? "Focus complete!" : "Break complete!")
        Notifier.send(title: wasFocus ? "Focus complete" : "Break complete",
                      body: wasFocus ? "Time for a break." : "Ready for another focus session?")
        if wasFocus && Prefs.autoStartBreaks { startFocus(focus.nextBreak) }
    }

    // MARK: Companion

    func toggleCompanion() { companion.toggle(); companionVisible = companion.shouldShow }
    func summon() { companion.summon(); companionVisible = companion.shouldShow }

    // MARK: Keyboard lock

    func toggleKeyboardLock() {
        if lock.active { lock.stop(); return }
        let confirmed = Dialog.confirm(
            "Clean keyboard?",
            "Pyro will block ordinary keyboard input for up to 60 seconds. Use the mouse Unlock button or Control + Option + Shift + Esc to unlock early. The trackpad remains usable.",
            action: "Start cleaning")
        guard confirmed else { return }
        switch lock.start() {
        case .started: break
        case .permissionRequired: Dialog.inform("Pyro needs Accessibility access", "Allow Pyro in System Settings → Privacy & Security → Accessibility, then try again.")
        case .unavailable: Dialog.inform("The keyboard was not locked", "macOS would not let Pyro intercept the keyboard. Check Accessibility and Input Monitoring in System Settings.")
        }
    }
}

@MainActor
enum Dialog {
    static func confirm(_ title: String, _ message: String, action: String, destructive: Bool = false) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        let button = alert.addButton(withTitle: action)
        alert.addButton(withTitle: "Cancel")
        if destructive {
            button.hasDestructiveAction = true
            // Return must not trigger something that cannot be undone.
            button.keyEquivalent = ""
        }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }

    static func inform(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
