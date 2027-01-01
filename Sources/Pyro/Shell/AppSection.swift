import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case home, focus, monitor, dragon
    case launcher, clipboard, actions, automations
    case junk, storage, largeFiles, duplicates, uninstaller, startup, history

    var id: String { rawValue }

    private var info: (String, String) {
        switch self {
        case .home: return ("Home", "house")
        case .focus: return ("Focus", "timer")
        case .monitor: return ("System monitor", "waveform.path.ecg")
        case .dragon: return ("Dragon", "flame")
        case .launcher: return ("Launcher", "magnifyingglass")
        case .clipboard: return ("Clipboard", "doc.on.clipboard")
        case .actions: return ("Quick actions", "bolt")
        case .automations: return ("Automations", "bolt.circle")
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

    /// Sidebar order. The first group has no heading.
    static let groups: [(String?, [AppSection])] = [
        (nil, [.home, .focus, .monitor, .dragon]),
        ("Everyday", [.launcher, .clipboard, .actions, .automations]),
        ("Clean up", [.junk, .storage, .largeFiles, .duplicates, .uninstaller, .startup, .history]),
    ]
}
