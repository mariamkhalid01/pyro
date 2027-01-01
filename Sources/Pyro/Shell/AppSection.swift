import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case home, focus, dragon
    case launcher, clipboard, snippets
    case actions, automations, windows
    case rename, images, textTools
    case junk, largeFiles, duplicates, uninstaller, history
    case monitor, storage, startup, ports

    var id: String { rawValue }

    private var info: (String, String) {
        switch self {
        case .home: return ("Home", "house")
        case .focus: return ("Focus", "timer")
        case .monitor: return ("System monitor", "waveform.path.ecg")
        case .dragon: return ("Dragons", "flame")
        case .launcher: return ("Launcher", "magnifyingglass")
        case .clipboard: return ("Clipboard", "doc.on.clipboard")
        case .actions: return ("Quick actions", "bolt")
        case .automations: return ("Automations", "bolt.circle")
        case .windows: return ("Windows", "macwindow.on.rectangle")
        case .textTools: return ("Text tools", "curlybraces")
        case .snippets: return ("Snippets", "text.quote")
        case .rename: return ("Rename files", "character.cursor.ibeam")
        case .images: return ("Images", "photo")
        case .ports: return ("Open ports", "network")
        case .junk: return ("Junk cleaner", "sparkles")
        case .storage: return ("Storage map", "internaldrive")
        case .largeFiles: return ("Large files", "doc.viewfinder")
        case .duplicates: return ("Duplicates", "square.on.square")
        case .uninstaller: return ("Uninstaller", "xmark.app")
        case .startup: return ("Startup items", "power")
        case .history: return ("Cleanup history", "clock.arrow.circlepath")
        }
    }
    var title: String { info.0 }
    var symbol: String { info.1 }
    /// The name used beside related pages, where the group already gives the context.
    var short: String {
        switch self {
        case .junk: return "Junk"
        case .history: return "History"
        case .monitor: return "Monitor"
        case .storage: return "Storage"
        case .startup: return "Startup"
        case .ports: return "Ports"
        case .rename: return "Rename"
        default: return title
        }
    }
    var hub: Hub { Hub.allCases.first { $0.sections.contains(self) }! }
}

/// A place in the sidebar. Most hold a few related pages.
enum Hub: String, CaseIterable, Identifiable {
    case home, focus, dragons, launch, actions, files, clean, mac
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .focus: return "Focus"
        case .dragons: return "Dragons"
        case .launch: return "Find and paste"
        case .actions: return "Shortcuts"
        case .files: return "Files and text"
        case .clean: return "Clean up"
        case .mac: return "This Mac"
        }
    }
    var symbol: String {
        switch self {
        case .home: return "house"
        case .focus: return "timer"
        case .dragons: return "flame"
        case .launch: return "magnifyingglass"
        case .actions: return "bolt"
        case .files: return "doc.text"
        case .clean: return "sparkles"
        case .mac: return "laptopcomputer"
        }
    }
    var sections: [AppSection] {
        switch self {
        case .home: return [.home]
        case .focus: return [.focus]
        case .dragons: return [.dragon]
        case .launch: return [.launcher, .clipboard, .snippets]
        case .actions: return [.actions, .automations, .windows]
        case .files: return [.rename, .images, .textTools]
        case .clean: return [.junk, .largeFiles, .duplicates, .uninstaller, .history]
        case .mac: return [.monitor, .storage, .startup, .ports]
        }
    }
}
