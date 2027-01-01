import AppKit

/// The menu bar menus shown while a Pyro window is open. Edit must exist for copy and paste to work.
@MainActor
enum MainMenu {
    static func build(model: AppModel) -> NSMenu {
        let bar = NSMenu()

        let app = NSMenu()
        app.add("About Pyro") { NSApp.activate(ignoringOtherApps: true); NSApp.orderFrontStandardAboutPanel(nil) }
        app.addItem(.separator())
        app.add("Settings…", key: ",") { model.openSettings?() }
        app.addItem(.separator())
        app.addItem(withTitle: "Hide Pyro", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit Pyro", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        attach(app, "Pyro", to: bar)

        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        attach(edit, "Edit", to: bar)

        let go = NSMenu(title: "Go")
        for (index, hub) in Hub.allCases.enumerated() {
            go.add(hub.title, symbol: hub.symbol, key: "\(index + 1)") { model.open(hub); model.openWindow?() }
        }
        for hub in Hub.allCases where hub.sections.count > 1 {
            go.addItem(.separator())
            for s in hub.sections { go.add(s.title, symbol: s.symbol) { model.show(s) } }
        }
        attach(go, "Go", to: bar)

        go.addItem(.separator())
        go.add("Command Bar", symbol: "command", key: "k") { model.palette.show(.everything) }

        let window = NSMenu(title: "Window")
        window.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        window.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        attach(window, "Window", to: bar)
        NSApp.windowsMenu = window
        return bar
    }

    private static func attach(_ menu: NSMenu, _ title: String, to bar: NSMenu) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        bar.addItem(item)
    }
}
