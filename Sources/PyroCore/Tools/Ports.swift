import Darwin
import Foundation

public struct ListeningPort: Identifiable, Hashable, Sendable {
    public let pid: Int32
    public let process: String
    public let port: Int
    /// True when other devices on the network can reach it, not just this Mac.
    public let open: Bool
    /// Part of macOS, so quitting it is not on offer.
    public var system = false
    public var id: String { "\(pid):\(port)" }
}

public enum Ports {
    /// Programs belonging to you that are waiting for connections. Seeing other users' needs an administrator, so those are left out.
    public static func listening() -> [ListeningPort]? {
        guard let out = Shell.run("/usr/sbin/lsof", ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fcn"]) else { return nil }
        return parse(out.text).map { var p = $0; p.system = isSystem(path: path(of: p.pid)); return p }
    }

    private static func path(of pid: Int32) -> String? {
        var buffer = [CChar](repeating: 0, count: 4096)
        return proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 ? String(cString: buffer) : nil
    }

    /// Anything that cannot be identified counts as part of the system, to be safe.
    static func isSystem(path: String?) -> Bool {
        guard let path else { return true }
        return ["/System/", "/usr/libexec/", "/usr/sbin/", "/usr/bin/", "/sbin/", "/bin/"].contains { path.hasPrefix($0) }
    }

    static func parse(_ text: String) -> [ListeningPort] {
        var pid: Int32 = 0, name = ""
        var found: [String: ListeningPort] = [:]
        for line in text.split(separator: "\n") {
            let value = String(line.dropFirst())
            switch line.first {
            case "p": pid = Int32(value) ?? 0
            case "c": name = value.replacingOccurrences(of: "\\x20", with: " ")
            case "n":
                guard let colon = value.lastIndex(of: ":"), let port = Int(value[value.index(after: colon)...]) else { continue }
                let host = value[..<colon]
                let open = !(host.hasPrefix("127.") || host == "[::1]" || host == "localhost")
                let p = ListeningPort(pid: pid, process: name, port: port, open: open || found["\(pid):\(port)"]?.open == true)
                found[p.id] = p
            default: break
            }
        }
        return found.values.sorted { ($0.port, $0.pid) < ($1.port, $1.pid) }
    }
}
