import Foundation

public struct StartupItem: Identifiable, Hashable, Sendable {
    public enum Scope: Sendable { case user, allUsers, system }
    public var path: String
    public var label: String
    public var program: String
    public var scope: Scope
    public var runsAtLogin: Bool
    public var staysRunning: Bool
    public var enabled: Bool
    /// The program it points to is gone, so it does nothing.
    public var broken: Bool
    public var id: String { path }
    /// Only the user's own items can be switched without an administrator.
    public var canToggle: Bool { scope == .user }
}

public enum StartupItems {
    public static func list(home: String = NSHomeDirectory(), disabled: Set<String>? = nil) -> [StartupItem] {
        let off = disabled ?? disabledLabels()
        let places: [(String, StartupItem.Scope)] = [(home + "/Library/LaunchAgents", .user), ("/Library/LaunchAgents", .allUsers), ("/Library/LaunchDaemons", .system)]
        return places.flatMap { folder, scope in
            (FileWalker.children(folder) ?? []).filter { $0.hasSuffix(".plist") }.sorted().compactMap { read(folder + "/" + $0, scope: scope, disabled: off) }
        }
    }

    static func read(_ path: String, scope: StartupItem.Scope, disabled: Set<String>) -> StartupItem? {
        guard let data = FileManager.default.contents(atPath: path),
              let d = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let label = d["Label"] as? String else { return nil }
        let program = d["Program"] as? String ?? (d["ProgramArguments"] as? [String])?.first ?? (d["BundleProgram"] as? String) ?? ""
        let keep = (d["KeepAlive"] as? Bool) ?? (d["KeepAlive"] != nil)
        return StartupItem(path: path, label: label, program: program, scope: scope,
                           runsAtLogin: d["RunAtLoad"] as? Bool ?? keep, staysRunning: keep,
                           enabled: !disabled.contains(label) && !(d["Disabled"] as? Bool ?? false),
                           broken: program.hasPrefix("/") && !FileManager.default.fileExists(atPath: program))
    }

    static var domain: String { "gui/\(getuid())" }

    static func disabledLabels() -> Set<String> {
        guard let out = Shell.run("/bin/launchctl", ["print-disabled", domain]) else { return [] }
        return parseDisabled(out.text)
    }

    /// Reads lines such as `"com.example.agent" => disabled` (older systems print `true`).
    static func parseDisabled(_ text: String) -> Set<String> {
        var set = Set<String>()
        for line in text.split(separator: "\n") {
            let parts = line.components(separatedBy: "=>")
            guard parts.count == 2 else { continue }
            let value = parts[1].trimmingCharacters(in: .whitespaces)
            if value == "disabled" || value == "true" { set.insert(parts[0].trimmingCharacters(in: CharacterSet(charactersIn: " \t\""))) }
        }
        return set
    }

    /// Turns one of the user's own items on or off. The file itself is not touched, so this can always be undone.
    /// Returns a message if it failed.
    public static func setEnabled(_ item: StartupItem, _ on: Bool) -> String? {
        guard item.canToggle else { return "Only your own startup items can be changed here." }
        let target = domain + "/" + item.label
        guard let r = Shell.run("/bin/launchctl", [on ? "enable" : "disable", target]) else { return "launchctl could not be started." }
        guard r.status == 0 else { return r.errorText.trimmingCharacters(in: .whitespacesAndNewlines) }
        // Apply now as well as at the next login. Failing here is normal if it was already in that state.
        _ = on ? Shell.run("/bin/launchctl", ["bootstrap", domain, item.path]) : Shell.run("/bin/launchctl", ["bootout", target])
        return nil
    }
}
