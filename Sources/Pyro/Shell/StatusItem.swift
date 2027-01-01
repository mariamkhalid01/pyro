import AppKit
import SwiftUI

/// The menu bar icon. Click opens the quick panel; right-click opens the plain menu.
@MainActor
final class StatusItem: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let model: AppModel

    init(model: AppModel) {
        self.model = model
        super.init()
        if let icon = DragonArt.load("idle") { icon.size = NSSize(width: 24, height: 20); item.button?.image = icon }
        else { item.button?.title = "🐉" }
        item.button?.imagePosition = .imageLeading
        item.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        item.button?.setAccessibilityLabel("Pyro")
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: QuickPanel(close: { [weak self] in self?.popover.close() }).environment(model))
        observe()
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            item.menu = Self.menu(model: model)
            item.button?.performClick(nil)
            item.menu = nil
        } else if popover.isShown {
            popover.close()
        } else if let button = item.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    /// Shows the countdown beside the icon, updating only when it changes.
    private func observe() {
        withObservationTracking {
            item.button?.title = model.focus.isActive ? " " + model.focus.display : ""
        } onChange: { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.observe() } }
        }
    }

    static func menu(model: AppModel) -> NSMenu {
        let menu = NSMenu()
        menu.add("Open Pyro", symbol: "macwindow") { model.openWindow?() }
        menu.addItem(.separator())
        if model.focus.isActive {
            menu.add(model.focus.isPaused ? "Resume" : "Pause", symbol: model.focus.isPaused ? "play" : "pause") { model.focus.togglePause() }
            menu.add("End session", symbol: "stop") { model.focus.cancel() }
        } else {
            menu.add("Start focus (\(Prefs.focusMinutes) min)", symbol: "timer") { model.startFocus(.focus) }
            menu.add("Start break (\(Prefs.breakMinutes) min)", symbol: "cup.and.saucer") { model.startFocus(.rest) }
        }
        menu.add(model.lock.active ? "Unlock keyboard" : "Clean keyboard…", symbol: "keyboard") { model.toggleKeyboardLock() }
        menu.addItem(.separator())
        menu.add("Summon the dragon", symbol: "flame") { model.summon() }
        menu.add(model.companion.shouldShow ? "Hide the dragon" : "Show the dragon") { model.toggleCompanion() }
        menu.add("Reset position") { model.companion.resetPosition(); model.companionVisible = true }
        menu.add("Say hello") { model.companion.greet() }
        menu.add("Take a nap") { model.companion.nap() }
        menu.addItem(.separator())
        menu.add("Settings…", key: ",") { model.openSettings?() }
        menu.add("Quit Pyro", key: "q") { NSApp.terminate(nil) }
        return menu
    }
}

struct QuickPanel: View {
    @Environment(AppModel.self) private var model
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if model.focus.isActive {
                VStack(alignment: .leading, spacing: 10) {
                    Text(model.focus.label.isEmpty ? model.focus.phase.title : model.focus.label)
                        .font(.system(size: 12, weight: .medium)).foregroundStyle(Design.soft)
                    Text(model.focus.display).font(.system(size: 38, weight: .semibold)).monospacedDigit()
                    ShareBar(fraction: 1 - model.focus.fractionRemaining, height: 6)
                    HStack {
                        Button(model.focus.isPaused ? "Resume" : "Pause") { model.focus.togglePause() }
                        Button("End") { model.focus.cancel() }
                        Spacer()
                        Button("+5 min") { model.focus.extend(minutes: 5) }
                    }
                }
            } else {
                HStack(spacing: 10) {
                    DragonImage(name: "idle").frame(width: 52, height: 44).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ready to focus").font(.system(size: 14, weight: .semibold)).fixedSize()
                        Text("\(model.focus.completedToday) finished today").fixedSize().font(.system(size: 12)).foregroundStyle(Design.soft)
                    }
                    Spacer()
                    Button("\(Prefs.focusMinutes) min") { model.startFocus(.focus); close() }.buttonStyle(.ember)
                }
            }
            Rectangle().fill(Design.hairline).frame(height: 1)
            VStack(spacing: 2) {
                item("Open Pyro", "macwindow") { model.openWindow?() }
                item("Command bar", "command") { model.palette.show(.everything) }
                item(model.lock.active ? "Unlock keyboard" : "Clean keyboard", "keyboard") { model.toggleKeyboardLock() }
                item(model.keepAwake.active ? "Let the Mac sleep" : "Keep the Mac awake", "cup.and.heat.waves") { QuickActions.run("awake.toggle", model) }
                item(model.companionVisible ? "Hide the dragon" : "Show the dragon", "flame") { model.toggleCompanion() }
                item("Settings", "gearshape") { model.openSettings?() }
            }
        }
        .padding(16).frame(width: 300).background(Design.deep).pyroStyle()
    }

    private func item(_ title: String, _ symbol: String, run: @escaping () -> Void) -> some View {
        HoverRow { close(); run() } label: {
            Image(systemName: symbol).frame(width: 20).foregroundStyle(Design.soft)
            Text(title)
            Spacer()
        }
    }
}

struct HoverRow<Label: View>: View {
    let action: () -> Void
    @ViewBuilder var label: Label
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) { label }
                .font(.system(size: 13))
                .padding(.horizontal, 8).padding(.vertical, 6)
                .background(hovering ? Design.text.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
