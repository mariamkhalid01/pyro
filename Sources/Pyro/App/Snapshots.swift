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
            windows.mainWindow?.setContentSize(ProcessInfo.processInfo.environment["PYRO_SMALL"] == nil ? NSSize(width: 1080, height: 720) : windows.mainWindow?.contentMinSize ?? .zero)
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
                if let w = windows.mainWindow { photograph(w, out.appendingPathComponent(section.rawValue + ".png")) }
            }
            if only?.contains("focus") ?? true, let w = windows.mainWindow {
                model.section = .focus
                model.startFocus(.focus, label: "Thesis chapter 2")
                try? await Task.sleep(for: .seconds(2))
                photograph(w, out.appendingPathComponent("focus-running.png"))
                model.focus.cancel()
            }
            if ProcessInfo.processInfo.environment["PYRO_ART"] != nil { exportArt(to: out) }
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
                ("x-quickpanel", wrap(QuickPanel {})), ("x-celebration", wrap(CelebrationCard(celebration: day) {}))]
    }

    private static func write(_ view: NSView, to url: URL) {
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }

    /// Pyro in every pose and the accessories by themselves, for the website.
    private static func exportArt(to out: URL) {
        func save(_ image: CGImage?, _ name: String) {
            guard let image else { return }
            try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: out.appendingPathComponent("art-\(name).png"))
        }
        for pose in Pose.all.keys {
            save(DragonArt.bitmap(DragonArt.dressed(pose, [])), pose)
            for item in Accessory.allCases { save(DragonArt.layer(pose, item), "\(pose)-\(item.rawValue)") }
        }
        for item in Accessory.allCases { save(DragonArt.bitmap(DragonArt.item(item)), "item-\(item.rawValue)") }
        let r = ImageRenderer(content: LairScene(ledge: 0.12, moon: UnitPoint(x: 0.74, y: 0.42)).frame(width: 1000, height: 560)); r.scale = 2
        save(r.cgImage, "scene")
    }

    // MARK: Rehearsal

    /// `PYRO_REHEARSE=/folder Pyro` runs the real app, photographs its own windows and logs who has the keyboard.
    static func rehearseIfRequested(model: AppModel, windows: Windows) {
        guard let folder = ProcessInfo.processInfo.environment["PYRO_REHEARSE"] else { return }
        let out = URL(fileURLWithPath: folder, isDirectory: true)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let front = { NSWorkspace.shared.frontmostApplication?.localizedName ?? "none" }
        Task {
            print("before:", front(), "due:", model.celebrations.birthday.isDue(at: Date()))
            let start = Date()
            for n in 0..<(model.celebrations.birthday.isDue(at: Date()) ? 14 : 4) {
                try? await Task.sleep(for: .milliseconds(1500))
                let sky = NSApp.windows.first { $0.isVisible && $0.frame.size == NSScreen.main?.frame.size }
                let t = Int(Date().timeIntervalSince(start) * 10)
                print("\(t) playing=\(model.celebrations.playing) front=\(front()) key=\(NSApp.keyWindow != nil) skyClicksThrough=\(sky?.ignoresMouseEvents.description ?? "-")")
                if let sky { photograph(sky, out.appendingPathComponent("sky-\(n).png")) }
            }
            print("celebrated:", !model.celebrations.birthday.isDue(at: Date()))
            model.section = .dragon; windows.showMain()
            try? await Task.sleep(for: .seconds(2))
            guard let w = windows.mainWindow else { return NSApp.terminate(nil) }
            print("new:", model.dragons.new.map(\.title), "wearing:", model.dragons.worn.map(\.title))
            photograph(w, out.appendingPathComponent("wear-0.png"))
            // Each click is "x,y" from the top left of the window, separated by spaces.
            let spots = (ProcessInfo.processInfo.environment["PYRO_CLICK"] ?? "388,444").split(separator: " ").map { $0.split(separator: ",").compactMap { Double($0) } }
            for (n, spot) in spots.enumerated() {
                for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                    if let e = NSEvent.mouseEvent(with: kind, location: NSPoint(x: spot[0], y: w.frame.height - spot[1]), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) { w.sendEvent(e) }
                }
                try? await Task.sleep(for: .milliseconds(1300))
                photograph(w, out.appendingPathComponent("wear-\(n + 1).png"))
            }
            model.companion.say("Hello!")
            try? await Task.sleep(for: .milliseconds(500))
            for (n, desk) in NSApp.windows.filter({ $0 is DinoPanel && $0.isVisible }).enumerated() { photograph(desk, out.appendingPathComponent("desk-\(n).png")) }
            model.startFocus(.focus)
            try? await Task.sleep(for: .seconds(1))
            for (n, desk) in NSApp.windows.filter({ $0 is DinoPanel && $0.isVisible }).enumerated() { photograph(desk, out.appendingPathComponent("desk-focus-\(n).png")) }
            model.focus.cancel()
            print("new after:", model.dragons.new.map(\.title), "wearing:", model.dragons.worn.map(\.title))
            NSApp.terminate(nil)
        }
    }

    /// What the window server shows for one of Pyro's own windows, including particles.
    private static func photograph(_ w: NSWindow, _ url: URL) {
        typealias Capture = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        guard let f = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return }
        guard let image = unsafeBitCast(f, to: Capture.self)(.null, 8, UInt32(w.windowNumber), 1 << 3 | 1)?.takeRetainedValue() else { print("no picture"); return }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
