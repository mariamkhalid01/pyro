import AppKit
import SwiftUI

/// Opens the main and settings windows. Pyro has a Dock icon only while one of them is open.
@MainActor
final class Windows: NSObject, NSWindowDelegate {
    private let model: AppModel
    private var main: NSWindow?
    private var settings: NSWindow?

    init(model: AppModel) { self.model = model }

    func showMain() {
        if main == nil {
            let host = NSHostingController(rootView: RootView().environment(model))
            host.sceneBridgingOptions = []
            host.sizingOptions = [.minSize]
            let w = NSWindow(contentViewController: host)
            w.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            w.title = "Pyro"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            w.isMovableByWindowBackground = true
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.setContentSize(NSSize(width: 1080, height: 720))
            w.minSize = NSSize(width: 832, height: 560)
            w.center()
            w.setFrameAutosaveName("PyroMain")
            main = w
        }
        present(main)
    }

    func showSettings() {
        if settings == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView().environment(model)))
            w.styleMask = [.titled, .closable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.isMovableByWindowBackground = true
            w.title = "Pyro Settings"
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.center()
            settings = w
        }
        present(settings)
    }

    var mainWindow: NSWindow? { main }

    private func present(_ window: NSWindow?) {
        NSApp.setActivationPolicy(.regular)
        model.permissions.refresh()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowDidBecomeKey(_ notification: Notification) { model.permissions.refresh() }

    func windowWillClose(_ notification: Notification) {
        let closing = notification.object as? NSWindow
        let others = [main, settings].compactMap { $0 }.filter { $0 !== closing && ($0.isVisible || $0.isMiniaturized) }
        if others.isEmpty { NSApp.setActivationPolicy(.accessory) }
    }
}
