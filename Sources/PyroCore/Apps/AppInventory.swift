import Foundation

public struct InstalledApp: Identifiable, Hashable, Sendable {
    public var path: String
    public var name: String
    public var bundleID: String
    public var version: String
    public var id: String { path }
    public init(path: String, name: String, bundleID: String, version: String) { self.path = path; self.name = name; self.bundleID = bundleID; self.version = version }
}

public struct AppFile: Identifiable, Hashable, Sendable {
    public enum Confidence: Sendable {
        /// Named with the app's own identifier.
        case certain
        /// Matched only by name, or kept in a folder several apps can share.
        case possible
    }
    public var path: String
    public var what: String
    public var bytes: Int64
    public var confidence: Confidence
    public var id: String { path }
}

public struct AppInventory: Sendable {
    let home: String
    let folders: [String]

    public init(home: String = NSHomeDirectory(), folders: [String]? = nil) {
        self.home = home
        self.folders = folders ?? ["/Applications", home + "/Applications"]
    }

    /// Apps the user installed. Apple's own are left out because macOS manages them.
    public func apps() -> [InstalledApp] {
        var found: [InstalledApp] = []
        func look(_ folder: String, depth: Int) {
            for name in FileWalker.children(folder) ?? [] where !name.hasPrefix(".") {
                let path = folder + "/" + name
                if name.hasSuffix(".app") {
                    if let app = Self.read(path), !app.bundleID.hasPrefix("com.apple.") { found.append(app) }
                } else if depth > 0 {
                    var isDir: ObjCBool = false
                    if FileManager.default.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue { look(path, depth: depth - 1) }
                }
            }
        }
        for f in folders { look(f, depth: 1) }
        return found.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    static func read(_ path: String) -> InstalledApp? {
        guard let data = FileManager.default.contents(atPath: path + "/Contents/Info.plist"),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let id = info["CFBundleIdentifier"] as? String, id.contains(".") else { return nil }
        let file = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
        return InstalledApp(path: path, name: file, bundleID: id, version: info["CFBundleShortVersionString"] as? String ?? "")
    }

    /// Files in the user's Library that belong to `app`.
    /// - Parameter others: every other installed app, so nothing of theirs is offered.
    public func leftovers(of app: InstalledApp, others: [InstalledApp]) -> [AppFile] {
        let id = app.bundleID.lowercased()
        let rivals = others.filter { $0.path != app.path }
        // Another copy of the same app still needs these files.
        if rivals.contains(where: { $0.bundleID.lowercased() == id }) { return [] }
        let rivalIDs = rivals.map { $0.bundleID.lowercased() }
        let nameShared = rivals.contains { $0.name.lowercased() == app.name.lowercased() }

        /// True for "id" and "id.something", unless that something is another installed app.
        func owned(_ name: String) -> Bool {
            let n = name.lowercased()
            guard n == id || n.hasPrefix(id + ".") else { return false }
            return !rivalIDs.contains { $0.hasPrefix(id + ".") && (n == $0 || n.hasPrefix($0 + ".")) }
        }

        let places: [(folder: String, what: String, byName: Bool)] = [
            ("Application Support", "Saved data", true), ("Caches", "Cache", true), ("Preferences", "Preferences", false),
            ("Preferences/ByHost", "Preferences", false), ("Saved Application State", "Window positions", false),
            ("HTTPStorages", "Web storage", false), ("WebKit", "Web data", false), ("Cookies", "Cookies", false),
            ("Containers", "App container", false), ("Application Scripts", "Scripts", false),
            ("LaunchAgents", "Startup item", false), ("Logs", "Logs", true),
        ]
        var out: [AppFile] = []
        func add(_ path: String, _ what: String, _ c: AppFile.Confidence) {
            out.append(AppFile(path: path, what: what, bytes: FileWalker.measure(path).bytes, confidence: c))
        }
        for place in places {
            let folder = home + "/Library/" + place.folder
            for name in FileWalker.children(folder) ?? [] {
                if owned(name) { add(folder + "/" + name, place.what, .certain) }
                else if place.byName, !nameShared, name.lowercased() == app.name.lowercased() { add(folder + "/" + name, place.what + " (matched by name)", .possible) }
            }
        }
        let groups = home + "/Library/Group Containers"
        for name in FileWalker.children(groups) ?? [] {
            let n = name.lowercased()
            // Group containers exist to be shared between apps, so these are never certain.
            if n == id || n.hasSuffix("." + id) || n.contains("." + id + ".") { add(groups + "/" + name, "Shared container", .possible) }
        }
        return out.sorted { $0.bytes > $1.bytes }
    }
}
