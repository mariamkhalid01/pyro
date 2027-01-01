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
    let launcher = LauncherModel()
    let clipboard = Clipboard()
    let keepAwake = KeepAwake()
    let hotKeys = HotKeys()
    let palette = Palette()
    let automations = Automations()
    let windows = WindowMover()
    let snippets = SnippetsModel()
    let rename = RenameModel()
    let images = ImagesModel()
    let junk = JunkModel()
    let storage = StorageModel()
    let largeFiles = LargeFilesModel()
    let duplicates = DuplicatesModel()
    let uninstaller = UninstallerModel()
    let startup = StartupModel()
    let lock = KeyboardLock()
    let celebrations = Celebrations()
    let dragons: DragonKeeper
    @ObservationIgnored let companion: CompanionController
    @ObservationIgnored private(set) lazy var breaks = BreakReminder(busy: { [unowned self] in focus.isActive || lock.active }) { [unowned self] in
        tell("You have been at it a while. Look away and stretch.")
    }

    var section: AppSection = .home { didSet { lastPage[section.hub] = section } }
    /// Going back to a group returns to the page you left.
    @ObservationIgnored private var lastPage: [Hub: AppSection] = [:]
    var companionVisible = !Prefs.companionHidden

    @ObservationIgnored var openWindow: (() -> Void)?
    @ObservationIgnored var openSettings: (() -> Void)?

    init() {
        dragons = DragonKeeper(focus: focus)
        companion = CompanionController(focus: focus, lock: lock)
        palette.model = self
        automations.model = self
        hotKeys.onPress = { [unowned self] name in
            switch name {
            case "palette": palette.toggle(.everything)
            case "clipboard": palette.toggle(.clipboard)
            default: QuickActions.run(name, self)
            }
        }
        lock.onChange = { [unowned self] in companion.lockChanged() }
        companion.greetings = { [unowned self] in dragonMood.greetings + PyroVoice.sayings }
        celebrations.busy = { [unowned self] in (focus.isActive && !focus.isPaused) || lock.active }
        cleanup.onCleaned = { [unowned self] in findTreasure(); companion.celebrate("\($0.bytes) cleared away!") }
        focus.onChange = { [unowned self] in companion.focusChanged() }
        focus.onFinish = { [unowned self] in finished($0) }
        findTreasure()
    }

    /// A short message from the dragon, or a notification when it is hidden.
    func tell(_ text: String) { companionVisible ? companion.say(text) : Notifier.send(title: "Pyro", body: text) }

    func show(_ section: AppSection) { self.section = section; openWindow?() }

    func open(_ hub: Hub) { section = lastPage[hub] ?? hub.sections[0] }

    // MARK: Focus

    func startFocus(_ phase: FocusPhase, minutes: Int? = nil, label: String = "") {
        focus.start(phase, minutes: minutes, label: label)
        companion.focusStarted()
        if phase == .focus { companion.say(PyroVoice.focusLine); automations.fire(.focusStarted) }
    }

    private func finished(_ record: FocusRecord) {
        findTreasure()
        if Prefs.focusSound { NSSound(named: "Glass")?.play() }
        let wasFocus = record.phase == .focus
        let progress = dragonProgress
        let news = !wasFocus ? "Break complete!" : progress.earned.map { "I earned the \($0.title.lowercased())!" } ?? progress.earnedEffect.map { "You earned the \($0.title.lowercased()) effect!" } ?? PyroVoice.finishLine
        companion.celebrate(news)
        Notifier.send(title: wasFocus ? "Focus complete" : "Break complete",
                      body: wasFocus ? (progress.earned.map { "\(dragonName) earned the \($0.title.lowercased()). Open Pyro to put it on." } ?? "Time for a break.") : "Ready for another focus session?")
        if wasFocus { automations.fire(.focusFinished) }
        if wasFocus && Prefs.autoStartBreaks { startFocus(focus.nextBreak) }
    }

    // MARK: Companion

    var dragonProgress: DragonProgress { dragons.progress }
    var dragonName: String { let n = UserDefaults.standard.string(forKey: Prefs.Key.dragonName) ?? ""; return n.isEmpty ? "Your dragon" : n }
    var treasures: Set<Treasure> { dragons.record.treasure }
    private func findTreasure() { dragons.keep(Treasure.earned(focus.records, cleaned: !cleanup.history.isEmpty)) }
    var dragonMood: DragonMood {
        .now(finishedToday: focus.completedToday, streak: focus.stats.streak(at: focus.now), hour: Calendar.current.component(.hour, from: Date()))
    }
    func applyDragon() { companion.applyPreferences() }

    func wear(_ item: Accessory) { dragons.putOn(item); applyDragon() }
    func takeOff(_ item: Accessory) { dragons.takeOff(item); applyDragon() }

    func toggleCompanion() { companion.toggle(); companionVisible = companion.shouldShow }
    func summon() { companion.summon(); companionVisible = companion.shouldShow }

    // MARK: Keyboard lock

    func toggleKeyboardLock() {
        if lock.active { lock.stop(); return }
        let seconds = Prefs.lockSeconds
        let confirmed = Dialog.confirm(
            "Clean keyboard?",
            "Pyro will block ordinary keyboard input for up to \(TimeInterval(seconds).spoken). To unlock sooner, click Unlock, or hold Esc for 3 seconds. The trackpad keeps working.\n\nThe power button and Touch ID are not blocked.",
            action: "Start cleaning")
        guard confirmed else { return }
        switch lock.start(seconds: TimeInterval(seconds)) {
        case .started: break
        case .permissionRequired: Dialog.inform("Pyro needs Accessibility access", "Allow Pyro in System Settings → Privacy & Security → Accessibility, then try again.")
        case .secureInput: Dialog.inform("The keyboard was not locked", "A password field is active somewhere, and macOS protects its keys from every app. Click away from it, then try again.")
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

extension TimeInterval {
    /// "60 seconds", "2 minutes".
    var spoken: String { self <= 90 ? "\(Int(self)) seconds" : Int(self / 60).counted("minute") }
}
