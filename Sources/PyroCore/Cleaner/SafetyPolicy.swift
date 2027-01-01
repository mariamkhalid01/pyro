import Darwin
import Foundation

public enum SafetyError: Error, Equatable, LocalizedError {
    case outsideAllowedFolder, protected, missing, changedLocation, separateVolume

    public var errorDescription: String? {
        switch self {
        case .outsideAllowedFolder: return "It is outside the folders Pyro may clean."
        case .protected: return "It is part of macOS or holds personal data that Pyro never removes."
        case .missing: return "It no longer exists."
        case .changedLocation: return "It now points somewhere else, so Pyro left it alone."
        case .separateVolume: return "It is a mounted disk."
        }
    }
}

/// The only judge of what Pyro may remove. Every removal calls `check` immediately before it happens.
public struct SafetyPolicy: Sendable {
    public let home: String

    public init(home: String = NSHomeDirectory()) { self.home = Self.real(home) ?? home }

    /// Places nothing may ever be removed from, whatever the caller says.
    private var forbiddenTrees: [String] {
        ["/System", "/Library", "/usr", "/bin", "/sbin", "/etc", "/private/etc", "/private/var/db", "/private/var/root", "/private/var/vm", "/cores", "/opt", "/Network"]
        + ["Library/Keychains", "Library/Mail", "Library/Messages", "Library/Safari", "Library/Photos",
           "Library/Mobile Documents", "Library/CloudStorage", "Library/Accounts", "Library/Calendars",
           "Library/Application Support/AddressBook", "Library/Application Support/com.apple.TCC",
           "Library/Application Support/MobileSync", ".ssh", ".gnupg"].map { home + "/" + $0 }
    }

    /// Folders whose contents may be removed but which must survive themselves.
    private var fixedFolders: Set<String> {
        var set: Set<String> = ["/", "/Applications", "/Applications/Utilities", "/Users", "/Users/Shared", "/Volumes", "/private", "/private/var", "/private/tmp", home]
        for name in ["Library", "Desktop", "Documents", "Downloads", "Movies", "Music", "Pictures", "Public", "Applications", ".Trash", ".config"] { set.insert(home + "/" + name) }
        // ~/Library/Caches, ~/Library/Preferences and so on.
        for name in FileWalker.children(home + "/Library") ?? [] { set.insert(home + "/Library/" + name) }
        return set
    }

    /// Checks something from one of the cleaner's own folders.
    /// - Parameter root: the folder it was found in. The item must still really be inside it.
    public func check(_ path: String, inside root: String) throws {
        let actual = try locate(path)
        guard let realRoot = Self.real(root) else { throw SafetyError.missing }
        guard Self.isInside(actual, realRoot) else { throw SafetyError.outsideAllowedFolder }
        try checkProtected(actual)
    }

    /// Checks something the user picked by hand: a file in their home folder, or an app.
    public func checkUserChoice(_ path: String) throws {
        let actual = try locate(path)
        let isApp = actual.hasSuffix(".app") && Self.isInside(actual, "/Applications")
        guard Self.isInside(actual, home) || isApp else { throw SafetyError.outsideAllowedFolder }
        try checkProtected(actual)
    }

    private func checkProtected(_ actual: String) throws {
        if fixedFolders.contains(actual) { throw SafetyError.protected }
        for tree in forbiddenTrees where actual == tree || Self.isInside(actual, tree) || Self.isInside(tree, actual) {
            throw SafetyError.protected
        }
        // A photo library is one package; removing pieces of it corrupts it.
        if actual.contains(".photoslibrary/") || actual.hasSuffix(".photoslibrary") { throw SafetyError.protected }
        var st = stat(), parent = stat()
        if lstat(actual, &st) == 0, lstat((actual as NSString).deletingLastPathComponent, &parent) == 0, st.st_dev != parent.st_dev {
            throw SafetyError.separateVolume
        }
    }

    /// Resolves every parent folder but not the item itself, so a link is judged as the link, not its target.
    private func locate(_ path: String) throws -> String {
        guard path.hasPrefix("/"), !path.contains("/../"), !path.hasSuffix("/..") else { throw SafetyError.outsideAllowedFolder }
        let ns = path as NSString
        let name = ns.lastPathComponent
        guard !name.isEmpty, name != "/", name != "." else { throw SafetyError.protected }
        guard let parent = Self.real(ns.deletingLastPathComponent) else { throw SafetyError.missing }
        let actual = parent == "/" ? "/" + name : parent + "/" + name
        var st = stat()
        guard lstat(actual, &st) == 0 else { throw SafetyError.missing }
        return actual
    }

    static func real(_ path: String) -> String? {
        guard let p = realpath(path, nil) else { return nil }
        defer { free(p) }
        return String(cString: p)
    }

    /// True only when `path` is strictly below `folder`. macOS disks usually ignore case, so this does too.
    static func isInside(_ path: String, _ folder: String) -> Bool {
        let base = folder.hasSuffix("/") ? folder : folder + "/"
        return path.count > base.count && path.lowercased().hasPrefix(base.lowercased())
    }
}
