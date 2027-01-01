import Foundation

public enum JunkKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case appCaches, browserCaches, logs, temporary, developer, installers, trash

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .appCaches: return "App caches"
        case .browserCaches: return "Browser caches"
        case .logs: return "Old logs"
        case .temporary: return "Temporary files"
        case .developer: return "Developer files"
        case .installers: return "Old installers"
        case .trash: return "Trash"
        }
    }

    public var explanation: String {
        switch self {
        case .appCaches: return "Files apps saved to load faster. Apps rebuild what they need, so the next launch may be slower."
        case .browserCaches: return "Saved copies of web pages and images. Your history, passwords and logins are not touched."
        case .logs: return "Activity and crash records more than a week old. Only useful when troubleshooting."
        case .temporary: return "Scratch files that nothing has changed for over a week."
        case .developer: return "Build output and package downloads. Tools fetch or rebuild these when needed, which can take a while."
        case .installers: return "Disk images and installer packages in Downloads that are over a month old."
        case .trash: return "Things you already threw away. Emptying the Trash is permanent."
        }
    }

    public var symbol: String {
        switch self {
        case .appCaches: return "square.stack.3d.up"
        case .browserCaches: return "globe"
        case .logs: return "doc.text"
        case .temporary: return "clock.arrow.circlepath"
        case .developer: return "hammer"
        case .installers: return "shippingbox"
        case .trash: return "trash"
        }
    }

    /// Whether items start out selected. Anything you might want back, or that is slow to rebuild, does not.
    public var selectedByDefault: Bool { [.appCaches, .browserCaches, .logs, .temporary].contains(self) }
}

/// One folder the scanner looks in, and which of its contents count as junk.
struct JunkSource {
    enum Rule: Equatable {
        /// Each thing directly inside the folder.
        case children
        /// Each thing directly inside, if nothing in it changed for this many days.
        case olderThan(days: Int)
        /// Files with these extensions, untouched for this many days.
        case files(extensions: Set<String>, days: Int)
    }
    var kind: JunkKind
    var folder: String
    var rule: Rule
    /// Shown instead of the file name when the folder belongs to one app.
    var owner: String?
}

public struct JunkCatalog: Sendable {
    let home: String
    let temporary: String

    public init(home: String = NSHomeDirectory(), temporary: String = NSTemporaryDirectory()) {
        self.home = home
        self.temporary = temporary
    }

    private static let browsers: [(String, String)] = [
        ("Safari", "com.apple.Safari"), ("Google Chrome", "Google/Chrome"), ("Firefox", "Firefox"),
        ("Microsoft Edge", "Microsoft Edge"), ("Brave", "BraveSoftware/Brave-Browser"), ("Arc", "Arc"),
        ("Opera", "com.operasoftware.Opera"), ("Vivaldi", "Vivaldi"), ("Chromium", "Chromium"),
    ]
    private static let developerCaches: Set<String> = ["Homebrew", "pip", "CocoaPods", "Yarn", "org.swift.swiftpm", "go-build", "node-gyp", "ms-playwright", "JetBrains", "electron", "typescript", "uv", "pnpm"]

    var sources: [JunkSource] {
        let caches = home + "/Library/Caches"
        var list: [JunkSource] = [JunkSource(kind: .appCaches, folder: caches, rule: .children)]
        list += Self.browsers.map { JunkSource(kind: .browserCaches, folder: caches + "/" + $0.1, rule: .children, owner: $0.0) }
        list += [
            JunkSource(kind: .logs, folder: home + "/Library/Logs", rule: .olderThan(days: 7)),
            JunkSource(kind: .temporary, folder: temporary, rule: .olderThan(days: 7)),
            JunkSource(kind: .developer, folder: home + "/Library/Developer/Xcode/DerivedData", rule: .children, owner: "Xcode build"),
            JunkSource(kind: .developer, folder: home + "/Library/Developer/Xcode/iOS DeviceSupport", rule: .children, owner: "Xcode device support"),
            JunkSource(kind: .developer, folder: home + "/.npm", rule: .children, owner: "npm"),
            JunkSource(kind: .developer, folder: home + "/.gradle/caches", rule: .children, owner: "Gradle"),
            JunkSource(kind: .installers, folder: home + "/Downloads", rule: .files(extensions: ["dmg", "pkg", "mpkg", "xip"], days: 30)),
            JunkSource(kind: .trash, folder: home + "/.Trash", rule: .children),
        ]
        list += Self.developerCaches.sorted().map { JunkSource(kind: .developer, folder: caches + "/" + $0, rule: .children, owner: $0) }
        return list
    }

    /// Names in ~/Library/Caches that the general app scan must leave alone: Apple's own, which macOS
    /// manages, and folders another category already covers.
    func isExcludedCache(_ name: String) -> Bool {
        if name.hasPrefix("com.apple.") || name.hasPrefix(".") || name == "CloudKit" || name == "Metadata" || name == "GeoServices" || name == "FamilyCircle" { return true }
        if Self.developerCaches.contains(name) { return true }
        return Self.browsers.contains { $0.1 == name || $0.1.hasPrefix(name + "/") }
    }
}
