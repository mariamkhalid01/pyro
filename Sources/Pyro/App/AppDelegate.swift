import AppKit
import PyroCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel!
    private var windows: Windows!
    private var statusItem: StatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        Prefs.registerDefaults()
        (UserDefaults.standard.string(forKey: Prefs.Key.appearance).flatMap(Appearance.init) ?? .dark).apply()
        Lair.shared.refresh()
        model = AppModel()
        windows = Windows(model: model)
        model.openWindow = { [unowned self] in windows.showMain() }
        model.openSettings = { [unowned self] in windows.showSettings() }
        model.companion.makeMenu = { [unowned self] in StatusItem.menu(model: model) }
        NSApp.mainMenu = MainMenu.build(model: model)

        #if DEBUG
        if Snapshots.runIfRequested(model: model, windows: windows) { return }
        #endif

        statusItem = StatusItem(model: model)
        model.hotKeys.activate()
        model.automations.activate()
        model.companion.launch()
        model.breaks.applyPreferences()
        model.celebrations.activate()
        if UserDefaults.standard.bool(forKey: Prefs.Key.onboarded) {
            NSApp.setActivationPolicy(.accessory)
        } else {
            windows.showMain()
        }

        #if DEBUG
        Snapshots.rehearseIfRequested(model: model, windows: windows)
        #endif

        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    }

    /// Opening Pyro again from Finder or Spotlight shows the window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        windows.showMain()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.lock.onChange = nil; model.lock.stop()
        model.keepAwake.stop()
        model.celebrations.stop()
        model.focus.onChange = nil
        model.focus.suspendForQuit()
        model.companion.shutDown()
    }

    @objc private func displaysChanged() { model.lock.stop(); model.celebrations.stop(); model.companion.displaysChanged() }
    @objc private func willSleep() { model.lock.stop(); model.companion.systemWillSleep() }
    @objc private func didWake() { model.companion.systemDidWake(); model.focus.tick(); model.automations.check(); model.celebrations.check() }
}
