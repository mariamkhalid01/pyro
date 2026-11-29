import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let pomodoro = Pomodoro()
    private let keyboardLock = KeyboardLock()
    private var cleaningPanel: NSPanel?
    @objc private func cleanKeyboard() {
        if keyboardLock.active { keyboardLock.stop(); return }
        let alert = NSAlert()
        alert.messageText = "Clean keyboard?"
        alert.informativeText = "Pyro will block ordinary keyboard input for up to 60 seconds. Use the mouse Unlock button or Control + Option + Shift + Esc to unlock early. The trackpad remains usable."
        alert.addButton(withTitle: "Start cleaning"); alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        switch keyboardLock.start() {
        case .started: break
        case .permissionRequired: showPermissionHelp("Allow Pyro in System Settings → Privacy & Security → Accessibility, then try again.")
        case .unavailable: showPermissionHelp("Keyboard interception could not start. Check Accessibility and Input Monitoring permissions. No keyboard lock was applied.")
        }
    }
    private func showPermissionHelp(_ message: String) {
        let alert = NSAlert(); alert.messageText = "Keyboard cleaning unavailable"; alert.informativeText = message
        alert.addButton(withTitle: "OK"); alert.runModal()
    }
    private func updateCleaning() {
        cleaningPanel?.orderOut(nil); cleaningPanel = nil
        avatar.guarding = keyboardLock.active
        if keyboardLock.active {
            endEntrance(); dismissBubble()
            let size = NSSize(width: 300, height: 230)
            let screen = NSScreen.main ?? NSScreen.screens.first
            let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
            let origin = NSPoint(x: visible.midX - size.width/2, y: visible.midY - size.height/2)
            let p = DinoPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = true; p.level = .floating
            p.isReleasedWhenClosed = false; p.hidesOnDeactivate = false
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            p.contentView = FirstMouseHostingView(rootView: CleaningCard(unlock: { [weak self] in self?.keyboardLock.stop() }))
            cleaningPanel = p; p.orderFrontRegardless()
            shouldShow = true; updateVisibility(); avatar.react(.idle)
            sayHello(message: "I'll guard your keyboard!")
        } else { sayHello(message: "Keyboard unlocked!") }
        rebuildMenu()
    }
    private var entrance: NSPanel?
    @objc private func summon() {
        guard entrance == nil, !sleeping, !keyboardLock.active, let screen = NSScreen.main else { return }
        dismissBubble(); panel.orderOut(nil)
        avatar.react(.idle); avatar.setActive(false)
        shouldShow = true
        UserDefaults.standard.set(false, forKey: "dino.hidden")
        pomodoro.visible = false
        updateTimerUI()
        let origin = NSPoint(x: screen.visibleFrame.minX + 22, y: screen.visibleFrame.minY + 20)
        panel.setFrameOrigin(origin)
        let target = avatar.frame.insetBy(dx: 2, dy: 2).offsetBy(dx: origin.x - screen.frame.minX, dy: origin.y - screen.frame.minY)
        let overlay = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        overlay.isOpaque = false; overlay.backgroundColor = .clear; overlay.hasShadow = false; overlay.ignoresMouseEvents = true; overlay.level = .floating; overlay.isReleasedWhenClosed = false
        overlay.hidesOnDeactivate = false
        overlay.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let view = DragonEntrance(frame: NSRect(origin: .zero, size: screen.frame.size), destination: target, finalArt: avatar.finalArt)
        overlay.contentView = view; entrance = overlay; overlay.orderFrontRegardless()
        view.play { [weak self, weak overlay] in
            DispatchQueue.main.async {
                guard let self = self, let overlay = overlay, self.entrance === overlay else { return }
                // Reveal the real widget before removing the final animation frame.
                self.entrance = nil
                PositionStore.save(self.panel.frame.origin)
                self.updateVisibility()
                overlay.orderOut(nil)
                self.sayHello(message: "You summoned me?")
            }
        }
    }
    private func endEntrance() { let old = entrance; entrance = nil; old?.orderOut(nil) }

    private var status: NSStatusItem!
    private var panel: DinoPanel!
    private var toggleItem: NSMenuItem!
    private var avatar: DinoView!
    private var interaction: DinoInteractionView!
    private var timerCard: TimerCard!
    private var cardVisible = false
    private var sleeping = false
    private var shouldShow = true
    private var bubble: NSPanel?
    private var bubbleTask: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let size = NSSize(width: 128, height: 110)
        panel = DinoPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let root = NSView(frame: NSRect(origin: .zero, size: size))
        let host = DinoView(frame: root.bounds)
        avatar = host
        host.frame = root.bounds
        host.autoresizingMask = []
        root.addSubview(host)
        interaction = DinoInteractionView(frame: root.bounds)
        interaction.autoresizingMask = []
        root.addSubview(interaction)
        timerCard = TimerCard(frame: NSRect(x: 0, y: 0, width: 244, height: 138))
        timerCard.isHidden = true
        timerCard.onDragStart = { [weak self] in self?.dismissBubble() }
        timerCard.onDragEnd = { [weak self] in self?.settlePosition() }
        timerCard.onPause = { [weak self] in self?.pauseTimer() }
        timerCard.onCancel = { [weak self] in self?.cancelTimer() }
        root.addSubview(timerCard, positioned: .below, relativeTo: host)
        panel.contentView = root
        interaction.onClick = { [weak self] in self?.avatar.react(.idle); self?.sayHello() }
        interaction.onDoubleClick = { [weak self] in self?.avatar.react(.happy); self?.sayHello() }
        interaction.onDragStart = { [weak self] in self?.dismissBubble(); if self?.avatar.isNapping == false { self?.avatar.react(.walking) } }
        interaction.onDragMove = { [weak self] in self?.avatar.extendWalk() }
        interaction.onDragEnd = { [weak self] in self?.settlePosition(); if self?.avatar.isNapping == false { self?.avatar.react(.idle) } }
        interaction.onContext = { [weak self] event in
            guard let self = self else { return }
            self.avatar.react(.idle)
            NSMenu.popUpContextMenu(self.makeMenu(), with: event, for: self.interaction)
        }
        panel.setFrameOrigin(PositionStore.clamp(PositionStore.restore() ?? PositionStore.defaultOrigin(size: size), size: size))
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let icon = DragonArt.load("idle") { icon.size = NSSize(width: 24, height: 21); icon.isTemplate = false; status.button?.image = icon } else { status.button?.title = "🐉" }
        status.button?.toolTip = "Pyro"
        let menu = makeMenu()
        toggleItem = menu.items.first(where: { $0.action == #selector(toggleDino) })
        status.menu = menu
        keyboardLock.onChange = { [weak self] in self?.updateCleaning() }
        pomodoro.onChange = { [weak self] in self?.updateTimerUI() }
        pomodoro.onFinish = { [weak self] phase in self?.finishSession(phase) }
        shouldShow = !UserDefaults.standard.bool(forKey: "dino.hidden")
        if shouldShow { summon() } else { updateVisibility() }
        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        nc.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    }
    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        for (title, action) in [("Summon Pyro", #selector(summon))] { let item = NSMenuItem(title: title, action: action, keyEquivalent: title == "Summon Pyro" ? "s" : ""); item.target = self; menu.addItem(item) }
        let timerItem = NSMenuItem(title: "Pomodoro", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        let info = NSMenuItem(title: pomodoro.active ? "\(pomodoro.phase.rawValue) — \(pomodoro.display)" : "Completed today: \(pomodoro.count)", action: nil, keyEquivalent: "")
        sub.addItem(info)
        let actions: [(String, Selector)] = pomodoro.active ? [(pomodoro.paused == nil ? "Pause" : "Resume", #selector(pauseTimer)), ("Cancel session", #selector(cancelTimer))] : [("Start focus (\(pomodoro.focusMinutes) min)", #selector(startFocus)), ("Start break (\(pomodoro.breakMinutes) min)", #selector(startBreak)), ("Set durations…", #selector(setDurations))]
        for (title, action) in actions { let item = NSMenuItem(title: title, action: action, keyEquivalent: ""); item.target = self; sub.addItem(item) }
        timerItem.submenu = sub; menu.addItem(timerItem)
        let clean = NSMenuItem(title: keyboardLock.active ? "Unlock keyboard" : "Clean keyboard…", action: #selector(cleanKeyboard), keyEquivalent: ""); clean.target = self; menu.addItem(clean)
        for title in ["Launch research — coming soon"] {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        menu.addItem(.separator())
        for (title, action) in [(shouldShow ? "Hide Pyro" : "Show Pyro", #selector(toggleDino)), ("Reset position", #selector(resetPosition)), ("Say hello", #selector(greetFromMenu)), ("Take a nap", #selector(nap))] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Pyro", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        return menu
    }
    private func updateVisibility() {
        toggleItem?.title = shouldShow ? "Hide Pyro" : "Show Pyro"
        avatar.setActive(shouldShow && !sleeping && entrance == nil)
        pomodoro.visible = shouldShow && !sleeping && entrance == nil
        updateTimerUI()
        if shouldShow && !sleeping && entrance == nil { panel.orderFrontRegardless() }
        else { dismissBubble(); panel.orderOut(nil) }
    }
    @objc private func toggleDino() {
        endEntrance()
        shouldShow.toggle()
        UserDefaults.standard.set(!shouldShow, forKey: "dino.hidden")
        updateVisibility()
    }
    @objc private func resetPosition() {
        endEntrance()
        panel.setFrameOrigin(PositionStore.defaultOrigin(size: panel.frame.size))
        settlePosition()
        shouldShow = true
        UserDefaults.standard.set(false, forKey: "dino.hidden")
        updateVisibility()
    }
    private func settlePosition() {
        dismissBubble()
        panel.setFrameOrigin(PositionStore.clamp(panel.frame.origin, size: panel.frame.size))
        PositionStore.save(panel.frame.origin)
    }
    @objc private func displaysChanged() { keyboardLock.stop(); endEntrance(); settlePosition(); updateVisibility() }
    @objc private func willSleep() { sleeping = true; keyboardLock.stop(); endEntrance(); updateVisibility() }
    @objc private func didWake() { sleeping = false; settlePosition(); updateVisibility(); pomodoro.refresh() }
    private func updateTimerUI() {
        let active = pomodoro.active
        if cardVisible != active {
            if entrance != nil { endEntrance(); panel.orderFrontRegardless(); avatar.setActive(shouldShow && !sleeping); pomodoro.visible = shouldShow && !sleeping }
            cardVisible = active
            dismissBubble()
            let size = active ? NSSize(width: 244, height: 210) : NSSize(width: 128, height: 110)
            let origin = PositionStore.clamp(panel.frame.origin, size: size)
            panel.setFrame(NSRect(origin: origin, size: size), display: false)
            let avatarFrame = active ? NSRect(x: 58, y: 132, width: 128, height: 78) : NSRect(x: 0, y: 0, width: 128, height: 110)
            avatar.frame = avatarFrame
            interaction.frame = avatarFrame
            timerCard.isHidden = !active
            avatar.sessionPose = active ? (pomodoro.phase == .focus ? .reading : .resting) : nil
        }
        if active && shouldShow && !sleeping {
            timerCard.update(title: pomodoro.phase == .focus ? "FOCUS SESSION" : "BREAK TIME", time: pomodoro.display, progress: pomodoro.progress, paused: pomodoro.paused != nil)
        }
        status.button?.toolTip = pomodoro.active ? "Pyro — \(pomodoro.display)" : "Pyro"
        if status.menu?.items.first(where: { $0.title == "Pomodoro" })?.submenu?.items.first?.title != nil {
            status.menu?.items.first(where: { $0.title == "Pomodoro" })?.submenu?.items.first?.title = pomodoro.active ? "\(pomodoro.phase.rawValue) — \(pomodoro.display)" : "Completed today: \(pomodoro.count)"
        }
    }
    private func rebuildMenu() { let menu = makeMenu(); toggleItem = menu.items.first(where: { $0.action == #selector(toggleDino) }); status.menu = menu }
    @objc private func startFocus() { endEntrance(); avatar.react(.idle); pomodoro.start(.focus); updateVisibility(); rebuildMenu() }
    @objc private func startBreak() { endEntrance(); avatar.react(.idle); pomodoro.start(.rest); updateVisibility(); rebuildMenu() }
    @objc private func pauseTimer() { pomodoro.pauseResume(); rebuildMenu() }
    @objc private func cancelTimer() { pomodoro.cancel(); rebuildMenu() }
    @objc private func setDurations() {
        let alert = NSAlert(); alert.messageText = "Pomodoro durations (minutes)"; alert.informativeText = "Enter focus and break durations, 1–180 minutes each."
        let fields = NSStackView(); fields.orientation = .vertical; fields.spacing = 8
        let focus = NSTextField(string: String(pomodoro.focusMinutes)); let rest = NSTextField(string: String(pomodoro.breakMinutes))
        for (label, field) in [("Focus", focus), ("Break", rest)] { fields.addArrangedSubview(NSTextField(labelWithString: label)); fields.addArrangedSubview(field); field.widthAnchor.constraint(equalToConstant: 180).isActive = true }
        fields.frame = NSRect(x: 0, y: 0, width: 200, height: 100); alert.accessoryView = fields; alert.addButton(withTitle: "Save"); alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { if let f = Int(focus.stringValue), let r = Int(rest.stringValue), (1...180).contains(f), (1...180).contains(r) { pomodoro.focusMinutes = f; pomodoro.breakMinutes = r; rebuildMenu() } else { NSSound.beep() } }
    }
    private func finishSession(_ phase: Pomodoro.Phase) {
        if !avatar.isNapping { avatar.react(.happy) }; NSSound.beep(); rebuildMenu()
        let content = UNMutableNotificationContent(); content.title = phase == .focus ? "Focus complete!" : "Break complete!"; content.body = phase == .focus ? "Fire and focus. Time for a break!" : "Ready for another focus session?"
        if Bundle.main.bundleIdentifier != nil { let center = UNUserNotificationCenter.current(); center.requestAuthorization(options: [.alert]) { allowed, _ in if allowed { center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)) { _ in } } } }
        if !avatar.isNapping { sayHello(message: content.title) }
    }
    private func showActions() {
        avatar.react(.idle)
        let menu = makeMenu()
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: interaction.bounds.maxY), in: interaction)
    }
    @objc private func nap() { dismissBubble(); avatar.react(.sleeping) }
    @objc private func greetFromMenu() { avatar.react(.idle); sayHello() }
    private func sayHello() { sayHello(message: nil) }
    private func sayHello(message: String?) {
        guard shouldShow, !sleeping, entrance == nil else { return }
        dismissBubble()
        let size = NSSize(width: 180, height: 48)
        let origin = NSPoint(x: panel.frame.midX - size.width/2, y: panel.frame.maxY + 4)
        let b = DinoPanel(contentRect: NSRect(origin: PositionStore.clamp(origin, size: size), size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        b.isOpaque = false; b.backgroundColor = .clear; b.level = .floating
        b.isReleasedWhenClosed = false; b.hidesOnDeactivate = false; b.ignoresMouseEvents = true
        b.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let messages = ["Rawr! Hello there.", "Fire and focus!", "Ready when you are."]
        b.contentView = NSHostingView(rootView: Text(message ?? messages.randomElement() ?? "Hello!").font(.system(size: 13, weight: .medium)).padding(10).frame(width: 180, height: 48).foregroundStyle(Color(nsColor: PyroTheme.cream)).background(Color(nsColor: PyroTheme.surface), in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(nsColor: PyroTheme.border), lineWidth: 1)))
        bubble = b; b.orderFrontRegardless()
        let task = DispatchWorkItem { [weak self] in self?.dismissBubble() }
        bubbleTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: task)
    }
    private func dismissBubble() { bubbleTask?.cancel(); bubbleTask = nil; bubble?.orderOut(nil); bubble = nil }
    func applicationWillTerminate(_ notification: Notification) {
        keyboardLock.onChange = nil; keyboardLock.stop(); endEntrance(); avatar.setActive(false)
        PositionStore.save(panel.frame.origin)
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
}
