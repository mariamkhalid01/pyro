#if DEBUG
import AppKit
import SwiftUI
import PyroCore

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
            if ProcessInfo.processInfo.environment["PYRO_LIGHT"] != nil { Appearance.light.apply() }
            windows.showMain()
            windows.mainWindow?.setContentSize(NSSize(width: 1080, height: 720))
            // Point scans at a prepared folder, so pictures never show real files.
            if let sample = ProcessInfo.processInfo.environment["PYRO_SCAN"] {
                let home = sample == "home" ? NSHomeDirectory() : sample
                model.junk.start()
                model.storage.start(home)
                model.largeFiles.scan.run { _ in LargeFileFinder.find(in: home, minimum: 50_000_000) }
                model.duplicates.folder = home
                model.duplicates.start()
                model.uninstaller.load()
                let deadline = Date().addingTimeInterval(45)
                while Date() < deadline, model.junk.scan.isRunning || model.storage.scan.isRunning || model.largeFiles.scan.isRunning || model.duplicates.scan.isRunning { try? await Task.sleep(for: .milliseconds(100)) }
                print("scans finished in \(Int(45 - deadline.timeIntervalSinceNow)) s")
                if let app = model.uninstaller.list.value?.first { model.uninstaller.choose(app) }
            }
            let files = PyroPaths.support.appendingPathComponent("files").path
            let samples = ((try? FileManager.default.contentsOfDirectory(atPath: files)) ?? []).map { files + "/" + $0 }
            model.rename.add(samples); model.images.add(samples)
            model.rename.rule.find = "IMG_"; model.rename.rule.replace = "Lisbon "
            if !samples.isEmpty { model.images.start() }
            for section in AppSection.allCases where only?.contains(section.rawValue) ?? true {
                model.section = section
                try? await Task.sleep(for: .milliseconds(section == .monitor ? 9_000 : section == .home ? 2_600 : 600))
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
        func wrap(_ v: some View) -> AnyView { AnyView(v.environment(model).environment(\.colorScheme, ProcessInfo.processInfo.environment["PYRO_LIGHT"] == nil ? .dark : .light)) }
        let day = Celebration(id: "birthday", title: "Happy birthday, Alex!", message: BirthdayPlan().celebration.message)
        return [("x-palette", wrap(PaletteView())), ("x-settings", wrap(SettingsView())), ("x-birthday", wrap(SettingsView(tab: .birthday))), ("x-onboarding", wrap(OnboardingView {})),
                ("x-quickpanel", wrap(QuickPanel {})), ("x-celebration", wrap(CelebrationCard(celebration: day, look: Prefs.dragonLook) {}))]
    }

    private static func write(_ view: NSView, to url: URL) {
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
