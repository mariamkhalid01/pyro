import AppKit
import SwiftUI
import PyroCore

/// Owns the dragon on the desktop: its panel, speech bubble, timer card and entrance flight.
@MainActor
final class CompanionController {
    private let focus: FocusController
    private let lock: KeyboardLock
    /// Lines the dragon may say when greeted.
    var greetings: () -> [String] = { ["Rawr! Hello there."] }
    /// Supplies the right-click menu.
    var makeMenu: (() -> NSMenu)?

    private let panel: DinoPanel
    private let avatar: DinoView
    private let interaction: DinoInteractionView
    private let timerCard: TimerCard
    private var cleaningPanel: NSPanel?
    private var entrance: NSPanel?
    private var bubble: NSPanel?
    private var bubbleTask: DispatchWorkItem?
    private var cardVisible = false
    private var sleeping = false
    private(set) var shouldShow = !Prefs.companionHidden

    private static var dragon: NSRect { NSRect(x: 0, y: 0, width: 128 * Prefs.dragonSize, height: 110 * Prefs.dragonSize) }
    /// The panel is a little taller than the dragon, so a hat has somewhere to go.
    private static var compact: NSSize { NSSize(width: dragon.width, height: (dragon.height * 1.24).rounded(.up)) }
    private static let withTimer = NSSize(width: 244, height: 234)

    init(focus: FocusController, lock: KeyboardLock) {
        self.focus = focus
        self.lock = lock
        let size = Self.compact
        panel = DinoPanel.floating(size: size)
        let root = NSView(frame: NSRect(origin: .zero, size: size))
        avatar = DinoView(frame: Self.dragon)
        avatar.autoresizingMask = []
        interaction = DinoInteractionView(frame: Self.dragon)
        interaction.autoresizingMask = []
        timerCard = TimerCard(frame: NSRect(x: 0, y: 0, width: 244, height: 138))
        timerCard.isHidden = true
        root.addSubview(timerCard); root.addSubview(avatar); root.addSubview(interaction)
        panel.contentView = root
        wire()
        applyPreferences()
        panel.setFrameOrigin(PositionStore.clamp(PositionStore.restore() ?? PositionStore.defaultOrigin(size: size), size: size))
    }

    private func wire() {
        timerCard.onDragStart = { [weak self] in self?.dismissBubble() }
        timerCard.onDragEnd = { [weak self] in self?.settlePosition() }
        timerCard.onPause = { [weak self] in self?.focus.togglePause() }
        timerCard.onCancel = { [weak self] in self?.focus.cancel() }
        interaction.onClick = { [weak self] in self?.avatar.react(.idle); self?.say() }
        interaction.onDoubleClick = { [weak self] in self?.avatar.react(.happy); self?.say() }
        interaction.onDragStart = { [weak self] in
            self?.dismissBubble()
            if self?.avatar.isNapping == false { self?.avatar.react(.walking) }
        }
        interaction.onDragEnd = { [weak self] in
            self?.settlePosition()
            if self?.avatar.isNapping == false { self?.avatar.react(.idle) }
        }
        interaction.onContext = { [weak self] event in
            guard let self, let menu = self.makeMenu?() else { return }
            self.avatar.react(.idle)
            NSMenu.popUpContextMenu(menu, with: event, for: self.interaction)
        }
    }

    // MARK: Visibility

    func launch() { if shouldShow { summon() } else { updateVisibility() } }

    func toggle() { setVisible(!shouldShow) }

    func setVisible(_ value: Bool) {
        endEntrance()
        shouldShow = value
        Prefs.companionHidden = !value
        updateVisibility()
    }

    func resetPosition() {
        endEntrance()
        panel.setFrameOrigin(PositionStore.defaultOrigin(size: panel.frame.size))
        settlePosition()
        setVisible(true)
    }

    func nap() { dismissBubble(); avatar.react(.sleeping) }
    func greet() { avatar.react(.idle); say() }

    func systemWillSleep() { sleeping = true; endEntrance(); updateVisibility() }
    func systemDidWake() { sleeping = false; settlePosition(); updateVisibility() }
    func displaysChanged() { endEntrance(); settlePosition(); updateVisibility() }

    func shutDown() {
        endEntrance(); dismissBubble(); avatar.setActive(false)
        PositionStore.save(panel.frame.origin)
    }

    private var onStage: Bool { shouldShow && !sleeping && entrance == nil }

    private func updateVisibility() {
        avatar.setActive(onStage)
        focusChanged()
        if onStage { panel.orderFrontRegardless() } else { dismissBubble(); panel.orderOut(nil) }
    }

    private func settlePosition() {
        dismissBubble()
        panel.setFrameOrigin(PositionStore.clamp(panel.frame.origin, size: panel.frame.size))
        PositionStore.save(panel.frame.origin)
    }

    // MARK: Entrance

    func summon() {
        guard entrance == nil, !sleeping, !lock.active, let screen = NSScreen.main else { return }
        dismissBubble(); panel.orderOut(nil)
        avatar.react(.idle); avatar.setActive(false)
        shouldShow = true
        Prefs.companionHidden = false
        focusChanged()
        let origin = NSPoint(x: screen.visibleFrame.minX + 22, y: screen.visibleFrame.minY + 20)
        panel.setFrameOrigin(origin)
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            PositionStore.save(origin); updateVisibility(); say("You summoned me?"); return
        }
        let target = avatar.frame.insetBy(dx: 2, dy: 2).offsetBy(dx: origin.x - screen.frame.minX, dy: origin.y - screen.frame.minY)
        let overlay = DinoPanel.floating(size: screen.frame.size)
        overlay.setFrame(screen.frame, display: false)
        overlay.ignoresMouseEvents = true
        let view = DragonEntrance(frame: NSRect(origin: .zero, size: screen.frame.size), destination: target, finalArt: avatar.finalArt)
        overlay.contentView = view; entrance = overlay; overlay.orderFrontRegardless()
        view.play { [weak self, weak overlay] in
            DispatchQueue.main.async {
                guard let self, let overlay, self.entrance === overlay else { return }
                // Reveal the real dragon before removing the final animation frame.
                self.entrance = nil
                PositionStore.save(self.panel.frame.origin)
                self.updateVisibility()
                overlay.orderOut(nil)
                DragonArt.forgetFlight()
                self.say("You summoned me?")
            }
        }
    }

    private func endEntrance() { let old = entrance; entrance = nil; old?.orderOut(nil); if old != nil { DragonArt.forgetFlight() } }

    // MARK: Focus

    func focusStarted() { endEntrance(); avatar.react(.idle); updateVisibility() }

    func focusChanged() {
        let active = focus.isActive
        if cardVisible != active {
            if entrance != nil { endEntrance(); panel.orderFrontRegardless(); avatar.setActive(onStage) }
            cardVisible = active
            dismissBubble()
            let size = active ? Self.withTimer : Self.compact
            let origin = PositionStore.clamp(panel.frame.origin, size: size)
            panel.setFrame(NSRect(origin: origin, size: size), display: false)
            let frame = active ? NSRect(x: 58, y: 132, width: 128, height: 78) : Self.dragon
            avatar.frame = frame
            interaction.frame = frame
            timerCard.isHidden = !active
        }
        let pose: DinoView.SessionPose? = active ? (focus.phase == .focus ? .reading : .resting) : nil
        if avatar.sessionPose != pose { avatar.sessionPose = pose }
        if active && onStage {
            let heading = focus.label.isEmpty ? (focus.phase == .focus ? "Focus session" : "Break time") : focus.label
            timerCard.update(title: heading, time: focus.display, progress: focus.fractionRemaining, paused: focus.isPaused)
        }
    }

    func celebrate(_ message: String) {
        guard !avatar.isNapping else { return }
        avatar.react(.celebrating)
        say(message)
    }

    /// Applies the outfit, size and behaviour.
    func applyPreferences() {
        avatar.outfit = Wardrobe.shared.worn
        avatar.effect = Prefs.dragonEffect
        avatar.lively = Prefs.dragonLively
        // Just above the desktop icons, or above ordinary windows.
        panel.level = Prefs.dragonOnTop ? .floating : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        guard !cardVisible, panel.frame.size != Self.compact else { return }
        panel.setFrame(NSRect(origin: PositionStore.clamp(panel.frame.origin, size: Self.compact), size: Self.compact), display: false)
        avatar.frame = Self.dragon
        interaction.frame = avatar.frame
    }

    // MARK: Keyboard lock

    func lockChanged() {
        cleaningPanel?.orderOut(nil); cleaningPanel = nil
        avatar.guarding = lock.active
        guard lock.active else { say("Keyboard unlocked!"); return }
        endEntrance(); dismissBubble()
        let size = CleaningCard.size
        let visible = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let p = DinoPanel.floating(size: size)
        p.hasShadow = true
        p.setFrameOrigin(NSPoint(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2))
        p.contentView = FirstMouseHostingView(rootView: CleaningCard(lock: lock))
        cleaningPanel = p; p.orderFrontRegardless()
        updateVisibility(); avatar.react(.idle)
        say("I'll guard your keyboard!")
    }

    // MARK: Speech

    func say(_ message: String? = nil) {
        guard onStage else { return }
        dismissBubble()
        let text = message ?? greetings().randomElement() ?? "Rawr!"
        let host = NSHostingView(rootView: SpeechBubble(text: text))
        let size = host.fittingSize
        let origin = NSPoint(x: panel.frame.midX - size.width / 2, y: avatar.outfit.contains { $0.place == .head } ? panel.frame.maxY + 2 : panel.frame.minY + avatar.frame.maxY + 4)
        let b = DinoPanel.floating(size: size)
        b.setFrameOrigin(PositionStore.clamp(origin, size: size))
        b.ignoresMouseEvents = true
        b.contentView = host
        bubble = b; b.orderFrontRegardless()
        let task = DispatchWorkItem { [weak self] in self?.dismissBubble() }
        bubbleTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8, execute: task)
    }

    private func dismissBubble() { bubbleTask?.cancel(); bubbleTask = nil; bubble?.orderOut(nil); bubble = nil }
}

private struct SpeechBubble: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .frame(maxWidth: 240)
            .foregroundStyle(Color(nsColor: PyroTheme.cream))
            .background(Color(nsColor: PyroTheme.surface), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color(nsColor: PyroTheme.flame).opacity(0.35)))
            .fixedSize()
    }
}
