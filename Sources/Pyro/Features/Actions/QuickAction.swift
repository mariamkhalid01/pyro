import AppKit
import PyroCore

/// Something Pyro can do in one step. The command bar, the Quick actions page, shortcuts and automations all share these.
struct QuickAction: Identifiable {
    enum Group: String, CaseIterable { case pyro = "Pyro", window = "Windows", routine = "Routines", screenshot = "Screenshots", finder = "Finder", system = "System", settings = "System Settings", page = "Go to" }
    let id: String
    let title: String
    var detail = ""
    let symbol: String
    let group: Group
    /// Extra words that should find it.
    var words = ""
    let run: @MainActor () -> Void
}

@MainActor
enum QuickActions {
    static func all(_ m: AppModel) -> [QuickAction] {
        var list: [QuickAction] = [
            .init(id: "focus.start", title: "Start focus session", detail: "\(Prefs.focusMinutes) minutes", symbol: "timer", group: .pyro, words: "pomodoro work") { m.startFocus(.focus) },
            .init(id: "focus.break", title: "Start a break", symbol: "cup.and.saucer", group: .pyro, words: "rest pause") { m.startFocus(m.focus.nextBreak) },
            .init(id: "focus.pause", title: "Pause or resume the timer", symbol: "playpause", group: .pyro) { m.focus.togglePause() },
            .init(id: "focus.end", title: "End the session", symbol: "stop", group: .pyro, words: "cancel stop") { m.focus.cancel() },
            .init(id: "keyboard.lock", title: m.lock.active ? "Unlock keyboard" : "Clean keyboard", detail: "Blocks key presses for a minute", symbol: "keyboard", group: .pyro, words: "lock wipe") { m.toggleKeyboardLock() },
            .init(id: "awake.toggle", title: m.keepAwake.active ? "Let the Mac sleep" : "Keep the Mac awake", detail: m.keepAwake.active ? m.keepAwake.status : "Until you turn it off", symbol: "cup.and.heat.waves", group: .pyro, words: "caffeine caffeinate sleep amphetamine") {
                m.keepAwake.active ? m.keepAwake.stop() : m.keepAwake.start(minutes: nil)
            },
            .init(id: "awake.hour", title: "Keep the Mac awake for an hour", symbol: "cup.and.heat.waves", group: .pyro, words: "caffeine") { m.keepAwake.start(minutes: 60) },
            .init(id: "dragon.summon", title: "Summon the dragon", symbol: "flame", group: .pyro) { m.summon() },
            .init(id: "dragon.toggle", title: m.companionVisible ? "Hide the dragon" : "Show the dragon", symbol: "flame", group: .pyro) { m.toggleCompanion() },

            .init(id: "shot.area", title: "Copy part of the screen", detail: "Drag to choose, then paste anywhere", symbol: "rectangle.dashed", group: .screenshot, words: "screenshot capture selection") { Screenshot.take(["-i", "-c"]) },
            .init(id: "shot.window", title: "Copy a window", detail: "Click the window you want", symbol: "macwindow", group: .screenshot, words: "screenshot capture") { Screenshot.take(["-i", "-w", "-c"]) },
            .init(id: "shot.file", title: "Save part of the screen", detail: "To the Desktop", symbol: "square.and.arrow.down", group: .screenshot, words: "screenshot capture file") { Screenshot.take(["-i", Screenshot.desktopFile()]) },
            .init(id: "shot.delay", title: "Save the screen in 5 seconds", detail: "Time to open a menu first", symbol: "timer", group: .screenshot, words: "screenshot delay") { Screenshot.take(["-T", "5", Screenshot.desktopFile()]) },

            .init(id: "screen.text", title: "Copy text from the screen", detail: "Works on images and videos too", symbol: "text.viewfinder", group: .screenshot, words: "ocr read recognise") { ScreenTools.copyText(m) },
            .init(id: "screen.colour", title: "Pick a colour from the screen", detail: "Copies its hex code", symbol: "eyedropper", group: .screenshot, words: "color hex dropper") { ScreenTools.pickColour(m) },

            .init(id: "finder.downloads", title: "Open Downloads", symbol: "arrow.down.circle", group: .finder) { Finder.open("Downloads") },
            .init(id: "finder.desktop", title: "Open Desktop folder", symbol: "menubar.dock.rectangle", group: .finder) { Finder.open("Desktop") },
            .init(id: "finder.documents", title: "Open Documents", symbol: "doc", group: .finder) { Finder.open("Documents") },
            .init(id: "finder.applications", title: "Open Applications", symbol: "app.dashed", group: .finder) { NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications")) },
            .init(id: "finder.library", title: "Open your Library folder", symbol: "books.vertical", group: .finder) { Finder.open("Library") },
            .init(id: "finder.trash", title: "Open Trash", symbol: "trash", group: .finder) { Finder.openTrash() },
            .init(id: "finder.hidden", title: "Show or hide hidden files", detail: "Restarts Finder", symbol: "eye", group: .finder, words: "dotfiles invisible") { Finder.toggleHidden() },

            .init(id: "system.saver", title: "Start the screen saver", symbol: "sparkles.tv", group: .system) { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/CoreServices/ScreenSaverEngine.app")) },
            .init(id: "system.display", title: "Turn off the display", symbol: "moon", group: .system, words: "sleep lock") { _ = Shell.run("/usr/bin/pmset", ["displaysleepnow"]) },
            .init(id: "system.eject", title: "Eject all external disks", symbol: "eject", group: .system, words: "usb unmount") { Disks.ejectAll() },
        ]
        list += WindowPlace.allCases.map { p in .init(id: "window.\(p.rawValue)", title: "Window: \(p.title.lowercased())", symbol: "macwindow", group: .window, words: "snap move resize tile") { m.windows.move(p) } }
        list.append(.init(id: "window.restore", title: "Window: put it back", symbol: "arrow.uturn.backward", group: .window, words: "restore undo") { m.windows.restore() })
        list.append(.init(id: "window.display", title: "Window: next display", symbol: "rectangle.on.rectangle", group: .window, words: "monitor screen move") { m.windows.nextDisplay() })
        list += m.automations.routines.map { r in .init(id: Automations.hotKey(r), title: r.name, detail: "Routine", symbol: "bolt.circle", group: .routine) { m.automations.run(r) } }
        let settings: [(String, String, SystemSettings)] = [
            ("Storage", "internaldrive", .storage), ("Battery", "battery.75", .battery), ("Displays", "display", .displays), ("Network", "network", .network),
            ("Keyboard", "keyboard", .keyboard), ("Notifications", "bell", .notifications), ("Login Items", "power", .loginItems), ("Accessibility access", "accessibility", .accessibility),
        ]
        list += settings.map { s in .init(id: "settings.\(s.0)", title: "\(s.0) settings", symbol: s.1, group: .settings, words: "preferences") { s.2.open() } }
        list += AppSection.allCases.map { s in .init(id: "page.\(s.rawValue)", title: s.title, detail: "Open in Pyro", symbol: s.symbol, group: .page) { m.show(s) } }
        return list
    }

    static func run(_ id: String, _ m: AppModel) { all(m).first { $0.id == id }?.run() }
}

@MainActor
enum Screenshot {
    static func desktopFile() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        return NSHomeDirectory() + "/Desktop/Pyro screenshot \(f.string(from: Date())).png"
    }

    static func allowed() -> Bool {
        // Without this permission the system tool quietly captures only the wallpaper.
        if CGPreflightScreenCaptureAccess() { return true }
        CGRequestScreenCaptureAccess()
        return false
    }

    static func take(_ arguments: [String]) {
        guard allowed() else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        p.arguments = arguments
        do { try p.run() } catch { Dialog.inform("Could not take a screenshot", error.localizedDescription) }
    }
}

@MainActor
enum Disks {
    static func ejectAll() {
        let keys: [URLResourceKey] = [.volumeIsEjectableKey, .volumeIsInternalKey, .volumeIsLocalKey]
        let volumes = (FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: .skipHiddenVolumes) ?? []).filter {
            let v = try? $0.resourceValues(forKeys: Set(keys))
            return v?.volumeIsLocal == true && (v?.volumeIsEjectable == true || v?.volumeIsInternal == false)
        }
        guard !volumes.isEmpty else { Dialog.inform("Nothing to eject", "No external disks are connected."); return }
        var failed: [String] = []
        for v in volumes { do { try NSWorkspace.shared.unmountAndEjectDevice(at: v) } catch { failed.append("\(v.lastPathComponent): \(error.localizedDescription)") } }
        if !failed.isEmpty { Dialog.inform("Some disks are still in use", failed.joined(separator: "\n")) }
    }
}

extension Finder {
    @MainActor static func open(_ folder: String) { NSWorkspace.shared.open(URL(fileURLWithPath: NSHomeDirectory() + "/" + folder)) }

    @MainActor static func toggleHidden() {
        let shown = UserDefaults(suiteName: "com.apple.finder")?.bool(forKey: "AppleShowAllFiles") ?? false
        _ = Shell.run("/usr/bin/defaults", ["write", "com.apple.finder", "AppleShowAllFiles", "-bool", shown ? "false" : "true"])
        _ = Shell.run("/usr/bin/killall", ["Finder"])
    }
}
