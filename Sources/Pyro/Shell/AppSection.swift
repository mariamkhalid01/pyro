import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case home, focus, monitor
    case junk, storage, largeFiles, duplicates, uninstaller, startup, history

    var id: String { rawValue }

    private var info: (String, String) {
        switch self {
        case .home: return ("Home", "house")
        case .focus: return ("Focus", "timer")
        case .monitor: return ("System monitor", "waveform.path.ecg")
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
        (nil, [.home, .focus, .monitor]),
        ("Clean up", [.junk, .storage, .largeFiles, .duplicates, .uninstaller, .startup, .history]),
    ]
}
