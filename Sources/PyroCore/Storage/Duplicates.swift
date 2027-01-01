import CryptoKit
import Foundation

public struct DuplicateGroup: Identifiable, Sendable {
    public var id: String
    public var bytes: Int64
    /// Oldest first; the first is suggested as the one to keep.
    public var files: [FoundFile]
    /// What removing all but one copy would give back.
    public var recoverable: Int64 { bytes * Int64(max(0, files.count - 1)) }
}

public enum DuplicateFinder {
    /// Groups files whose contents are identical, confirmed with SHA-256 over the whole file.
    /// Returns nil if cancelled.
    public static func find(in root: String, minimum: Int64 = 1_000_000, progress: (String) -> Void = { _ in }) -> [DuplicateGroup]? {
        // 1. Only files of exactly the same length can match.
        var bySize: [Int64: [FoundFile]] = [:]
        var seen = Set<UInt64>()
        FileWalker.walk(root) { e in
            if e.isDirectory {
                if e.path != root, UserFiles.shouldSkip(e.path, root: root) { return .skipFolder }
                progress(e.path)
            } else if !e.isSymlink, !e.inCloudOnly, e.length >= minimum, seen.insert(e.inode).inserted {
                bySize[e.length, default: []].append(FoundFile(path: e.path, bytes: e.length, modified: e.modified))
            }
            return .go
        }
        // 2. Compare the first part, then 3. the whole file.
        var groups: [DuplicateGroup] = []
        for (size, files) in bySize where files.count > 1 {
            if Task.isCancelled { return nil }
            for candidates in split(files, by: { digest($0.path, limit: 65_536) }) {
                for (key, same) in keyed(candidates, by: { f in progress(f.path); return digest(f.path) }) where same.count > 1 {
                    groups.append(DuplicateGroup(id: key, bytes: size, files: same.sorted { ($0.modified, $0.path) < ($1.modified, $1.path) }))
                }
            }
        }
        return Task.isCancelled ? nil : groups.sorted { ($0.recoverable, $1.id) > ($1.recoverable, $0.id) }
    }

    private static func split(_ files: [FoundFile], by key: (FoundFile) -> String?) -> [[FoundFile]] {
        keyed(files, by: key).values.filter { $0.count > 1 }
    }

    private static func keyed(_ files: [FoundFile], by key: (FoundFile) -> String?) -> [String: [FoundFile]] {
        var out: [String: [FoundFile]] = [:]
        for f in files { if let k = key(f) { out[k, default: []].append(f) } }
        return out
    }

    /// SHA-256 of a file, or of its first `limit` bytes. Nil if unreadable or cancelled.
    public static func digest(_ path: String, limit: Int = .max) -> String? {
        guard let handle = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? handle.close() }
        var hash = SHA256(), left = limit
        while left > 0 {
            if Task.isCancelled { return nil }
            var ended = false
            do {
                try autoreleasepool {
                    guard let data = try handle.read(upToCount: min(left, 1 << 20)), !data.isEmpty else { ended = true; return }
                    hash.update(data: data)
                    left -= data.count
                }
            } catch { return nil }
            if ended { break }
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// Run just before removal: keeps only paths that still match a copy that is staying.
    public static func confirm(_ group: DuplicateGroup, removing: Set<String>) -> [FoundFile] {
        let staying = group.files.filter { !removing.contains($0.path) }
        guard staying.contains(where: { digest($0.path) == group.id }) else { return [] }
        return group.files.filter { removing.contains($0.path) && digest($0.path) == group.id }
    }
}
