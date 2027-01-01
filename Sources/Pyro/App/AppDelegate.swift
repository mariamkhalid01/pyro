import AppKit
import PyroCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var focus: FocusController!
    private var companion: CompanionController!
    private let keyboardLock = KeyboardLock()
    private var status: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        Prefs.registerDefaults()
        focus = FocusController()
        companion = CompanionController(focus: focus, lock: keyboardLock)
        companion.makeMenu = { [unowned self] in makeMenu() }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let icon = DragonArt.load("idle") { icon.size = NSSize(width: 24, height: 21); status.button?.image = icon } else { status.button?.title = "🐉" }
        status.button?.toolTip = "Pyro"
        keyboardLock.onChange = { [unowned self] in companion.lockChanged(); rebuildMenu() }
        focus.onChange = { [unowned self] in
            companion.focusChanged()
            status.button?.toolTip = focus.isActive ? "Pyro — \(focus.display)" : "Pyro"
        }
        focus.onFinish = { [unowned self] in finished($0) }
        rebuildMenu()
        companion.launch()
        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        keyboardLock.onChange = nil; keyboardLock.stop()
        focus.onChange = nil
        focus.suspendForQuit()
        companion.shutDown()
    }

    @objc private func displaysChanged() { keyboardLock.stop(); companion.displaysChanged() }
    @objc private func willSleep() { keyboardLock.stop(); companion.systemWillSleep() }
    @objc private func didWake() { companion.systemDidWake(); focus.tick() }

    private func rebuildMenu() { status.menu = makeMenu() }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.add("Summon Pyro", key: "s") { [unowned self] in companion.summon() }
        let timer = NSMenuItem(title: "Focus", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        if focus.isActive {
            sub.add(focus.isPaused ? "Resume" : "Pause") { [unowned self] in focus.togglePause(); rebuildMenu() }
            sub.add("End session") { [unowned self] in focus.cancel(); rebuildMenu() }
        } else {
            sub.add("Start focus (\(Prefs.focusMinutes) min)") { [unowned self] in start(.focus) }
            sub.add("Start break (\(Prefs.breakMinutes) min)") { [unowned self] in start(.rest) }
        }
        timer.submenu = sub
        menu.addItem(timer)
        menu.add(keyboardLock.active ? "Unlock keyboard" : "Clean keyboard…") { [unowned self] in cleanKeyboard() }
        menu.addItem(.separator())
        menu.add(companion.shouldShow ? "Hide Pyro" : "Show Pyro") { [unowned self] in companion.toggle(); rebuildMenu() }
        menu.add("Reset position") { [unowned self] in companion.resetPosition(); rebuildMenu() }
        menu.add("Say hello") { [unowned self] in companion.greet() }
        menu.add("Take a nap") { [unowned self] in companion.nap() }
        menu.addItem(.separator())
        menu.add("Quit Pyro", key: "q") { NSApp.terminate(nil) }
        return menu
    }

    private func start(_ phase: FocusPhase) { focus.start(phase); companion.focusStarted(); rebuildMenu() }

    private func cleanKeyboard() {
        if keyboardLock.active { keyboardLock.stop(); return }
        let alert = NSAlert()
        alert.messageText = "Clean keyboard?"
        alert.informativeText = "Pyro will block ordinary keyboard input for up to 60 seconds. Use the mouse Unlock button or Control + Option + Shift + Esc to unlock early. The trackpad remains usable."
        alert.addButton(withTitle: "Start cleaning"); alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        switch keyboardLock.start() {
        case .started: break
        case .permissionRequired: explain("Allow Pyro in System Settings → Privacy & Security → Accessibility, then try again.")
        case .unavailable: explain("Keyboard interception could not start. Check Accessibility and Input Monitoring permissions. No keyboard lock was applied.")
        }
    }

    private func explain(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Keyboard cleaning unavailable"; alert.informativeText = message
        alert.runModal()
    }

    private func finished(_ record: FocusRecord) {
        rebuildMenu()
        if Prefs.focusSound { NSSound(named: "Glass")?.play() }
        let wasFocus = record.phase == .focus
        companion.celebrate(wasFocus ? "Focus complete!" : "Break complete!")
        Notifier.send(title: wasFocus ? "Focus complete" : "Break complete",
                      body: wasFocus ? "Time for a break." : "Ready for another focus session?")
        if wasFocus && Prefs.autoStartBreaks { start(focus.nextBreak) }
    }
}
