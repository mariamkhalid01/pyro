import Foundation

public struct RenameRule: Equatable, Sendable {
    public enum Case: String, CaseIterable, Sendable { case keep = "Keep", lower = "lowercase", upper = "UPPERCASE", title = "Title Case" }
    public var find = ""
    public var replace = ""
    public var usesPattern = false
    public var prefix = ""
    public var suffix = ""
    public var letterCase = Case.keep
    public var numbered = false
    public var firstNumber = 1
    public init() {}
}

public struct RenamePlan: Equatable, Sendable {
    public struct Entry: Equatable, Identifiable, Sendable {
        public var id: String { path }
        public let path: String
        public let newName: String
        public var problem: String?
        public var oldName: String { (path as NSString).lastPathComponent }
        public var changes: Bool { oldName != newName }
        public var newPath: String { ((path as NSString).deletingLastPathComponent as NSString).appendingPathComponent(newName) }
    }
    public var entries: [Entry]
    public var problem: String?
    public init(entries: [Entry], problem: String? = nil) { self.entries = entries; self.problem = problem }
    public var changeCount: Int { entries.filter(\.changes).count }
    public var ready: Bool { problem == nil && changeCount > 0 && entries.allSatisfy { $0.problem == nil } }
}

public enum Renamer {
    public static func plan(_ paths: [String], _ rule: RenameRule, exists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }) -> RenamePlan {
        var regex: NSRegularExpression?
        if rule.usesPattern, !rule.find.isEmpty {
            regex = try? NSRegularExpression(pattern: rule.find)
            if regex == nil { return RenamePlan(entries: paths.map { .init(path: $0, newName: ($0 as NSString).lastPathComponent) }, problem: "That pattern is not valid.") }
        }
        let digits = max(2, String(rule.firstNumber + paths.count - 1).count)
        var entries = paths.enumerated().map { i, path -> RenamePlan.Entry in
            let name = (path as NSString).lastPathComponent
            // The extension is left alone, so a file never stops opening in its app.
            let ext = (name as NSString).pathExtension
            var stem = ext.isEmpty ? name : (name as NSString).deletingPathExtension
            if let regex { stem = regex.stringByReplacingMatches(in: stem, range: NSRange(stem.startIndex..., in: stem), withTemplate: rule.replace) }
            else if !rule.find.isEmpty { stem = stem.replacingOccurrences(of: rule.find, with: rule.replace) }
            switch rule.letterCase {
            case .keep: break
            case .lower: stem = stem.lowercased()
            case .upper: stem = stem.uppercased()
            case .title: stem = stem.capitalized
            }
            stem = rule.prefix + stem + rule.suffix
            if rule.numbered { stem += (stem.isEmpty ? "" : " ") + String(format: "%0\(digits)d", rule.firstNumber + i) }
            var e = RenamePlan.Entry(path: path, newName: ext.isEmpty ? stem : stem + "." + ext)
            if stem.trimmingCharacters(in: .whitespaces).isEmpty { e.problem = "The name would be empty." }
            else if e.newName.contains("/") || e.newName.contains(":") { e.problem = "Names cannot contain / or :" }
            else if e.changes, e.newName.hasPrefix(".") { e.problem = "A name starting with a dot would hide the file." }
            else if e.newName.utf8.count > 255 { e.problem = "The name is too long." }
            return e
        }
        // Most Mac disks treat "A" and "a" as the same name.
        let targets = Dictionary(grouping: entries, by: { $0.newPath.lowercased() })
        let moving = Set(entries.filter(\.changes).map { $0.path.lowercased() })
        for i in entries.indices where entries[i].problem == nil {
            let key = entries[i].newPath.lowercased()
            if targets[key]!.count > 1 { entries[i].problem = "Two files would get this name." }
            else if entries[i].changes, !moving.contains(key), exists(entries[i].newPath) { entries[i].problem = "Another file already has this name." }
        }
        return RenamePlan(entries: entries)
    }

    /// Renames everything or nothing. Returns what to pass to `undo`.
    @discardableResult
    public static func apply(_ plan: RenamePlan) throws -> [(from: String, to: String)] {
        guard plan.ready else { throw CocoaError(.fileWriteInvalidFileName) }
        return try move(plan.entries.filter(\.changes).map { ($0.path, $0.newPath) })
    }

    public static func undo(_ done: [(from: String, to: String)]) throws { try move(done.map { ($0.to, $0.from) }) }

    /// Goes through temporary names, so files can swap names with each other.
    @discardableResult
    private static func move(_ pairs: [(String, String)]) throws -> [(from: String, to: String)] {
        let fm = FileManager.default
        var steps: [(String, String)] = []
        func step(_ a: String, _ b: String) throws { try fm.moveItem(atPath: a, toPath: b); steps.append((a, b)) }
        do {
            let parked = pairs.map { ($0.0, (($0.0 as NSString).deletingLastPathComponent as NSString).appendingPathComponent(".pyro-\(UUID().uuidString)"), $0.1) }
            for p in parked { try step(p.0, p.1) }
            for p in parked { try step(p.1, p.2) }
        } catch {
            for (a, b) in steps.reversed() { try? fm.moveItem(atPath: b, toPath: a) }
            throw error
        }
        return pairs.map { (from: $0.0, to: $0.1) }
    }
}
