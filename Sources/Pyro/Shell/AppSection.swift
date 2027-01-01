import Foundation

enum AppSection: String, CaseIterable, Identifiable {
    case home, focus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .focus: return "Focus"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house"
        case .focus: return "timer"
        }
    }

    /// Sidebar order. The first group has no heading.
    static let groups: [(String?, [AppSection])] = [
        (nil, [.home, .focus]),
    ]
}
