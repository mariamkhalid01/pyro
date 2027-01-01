import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case home, focus
    case junk, history

    var id: String { rawValue }

    private var info: (String, String) {
        switch self {
        case .home: return ("Home", "house")
        case .focus: return ("Focus", "timer")
        case .junk: return ("Junk cleaner", "sparkles")
        case .history: return ("Cleanup history", "clock.arrow.circlepath")
        }
    }
    var title: String { info.0 }
    var symbol: String { info.1 }

    /// Sidebar order. The first group has no heading.
    static let groups: [(String?, [AppSection])] = [
        (nil, [.home, .focus]),
        ("Clean up", [.junk, .history]),
    ]
}
