#if DEBUG
import AppKit
import SwiftUI

/// Development aid: `PYRO_SNAPSHOTS=/folder Pyro` draws every page to a PNG and quits.
/// Use it with `PYRO_DATA_DIR` so it never touches real data.
@MainActor
enum Snapshots {
    static func runIfRequested(model: AppModel, windows: Windows) -> Bool {
        guard let folder = ProcessInfo.processInfo.environment["PYRO_SNAPSHOTS"] else { return false }
        let only = ProcessInfo.processInfo.environment["PYRO_SECTIONS"]?.split(separator: ",").map(String.init)
        let out = URL(fileURLWithPath: folder, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        Task {
            UserDefaults.standard.set(true, forKey: Prefs.Key.onboarded)
            windows.showMain()
            windows.mainWindow?.setContentSize(NSSize(width: 1080, height: 720))
            if ProcessInfo.processInfo.environment["PYRO_SCAN"] != nil {
                model.junk.start()
                while model.junk.scan.isRunning { try? await Task.sleep(for: .milliseconds(100)) }
            }
            for section in AppSection.allCases where only?.contains(section.rawValue) ?? true {
                model.section = section
                try? await Task.sleep(for: .milliseconds(700))
                if let view = windows.mainWindow?.contentView?.superview { write(view, to: out.appendingPathComponent(section.rawValue + ".png")) }
            }
            for (name, view) in extras(model) {
                let host = NSHostingView(rootView: view)
                host.frame.size = host.fittingSize
                let w = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
                w.contentView = host
                w.orderFrontRegardless()
                try? await Task.sleep(for: .milliseconds(400))
                write(host, to: out.appendingPathComponent(name + ".png"))
                w.orderOut(nil)
            }
            NSApp.terminate(nil)
        }
        return true
    }

    private static func extras(_ model: AppModel) -> [(String, AnyView)] {
        func wrap(_ v: some View) -> AnyView { AnyView(v.environment(model).background(Color(nsColor: .windowBackgroundColor))) }
        return [("x-settings", wrap(SettingsView())), ("x-onboarding", wrap(OnboardingView {})), ("x-quickpanel", wrap(QuickPanel {}))]
    }

    private static func write(_ view: NSView, to url: URL) {
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
