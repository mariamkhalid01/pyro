import Darwin
import Foundation

public struct FileEntry: Sendable {
    public var path: String
    /// Space used on disk, which is what deleting would give back.
    public var allocated: Int64
    public var length: Int64
    public var modified: Date
    public var isDirectory: Bool
    public var isSymlink: Bool
    public var device: Int32
    public var inode: UInt64
    /// Only a placeholder is on this Mac; the contents are in iCloud or another cloud drive.
    public var inCloudOnly: Bool
}

public struct FolderMeasure: Equatable, Sendable {
    public var bytes: Int64 = 0
    public var files: Int = 0
    public var newest: Date = .distantPast
    /// Folders macOS would not let Pyro read.
    public var unreadable: Int = 0
    public init() {}
}

/// Fast directory walking on `fts`. Never follows symlinks and never crosses onto another volume.
public enum FileWalker {
    public enum Step { case go, skipFolder, stop }

    /// Visits everything under `root`, including `root` itself. Stops when the current task is cancelled.
    /// - Parameters:
    ///   - onUnreadable: called with each path that could not be read.
    ///   - leave: called with each folder once everything inside it has been visited.
    public static func walk(_ root: String, onUnreadable: (String) -> Void = { _ in }, leave: (String) -> Void = { _ in }, visit: (FileEntry) -> Step) {
        guard let first = strdup(root) else { return }
        defer { free(first) }
        var argv: [UnsafeMutablePointer<CChar>?] = [first, nil]
        guard let stream = fts_open(&argv, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else { return }
        defer { fts_close(stream) }
        var count = 0
        while let node = fts_read(stream) {
            count += 1
            if count & 0xFF == 0, Task.isCancelled { return }
            let info = Int32(node.pointee.fts_info)
            switch info {
            case FTS_DP:
                leave(String(cString: node.pointee.fts_path))
                continue
            case FTS_DNR, FTS_ERR, FTS_NS:
                onUnreadable(String(cString: node.pointee.fts_path))
                continue
            default: break
            }
            guard let st = node.pointee.fts_statp?.pointee else { continue }
            let entry = FileEntry(
                path: String(cString: node.pointee.fts_path),
                allocated: Int64(st.st_blocks) * 512,
                length: Int64(st.st_size),
                modified: Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec)),
                isDirectory: info == FTS_D,
                isSymlink: info == FTS_SL || info == FTS_SLNONE,
                device: st.st_dev, inode: UInt64(st.st_ino),
                inCloudOnly: st.st_flags & UInt32(SF_DATALESS) != 0)
            switch visit(entry) {
            case .go: break
            case .skipFolder: if info == FTS_D { fts_set(stream, node, FTS_SKIP) }
            case .stop: return
            }
        }
    }

    public static func measure(_ path: String) -> FolderMeasure {
        var m = FolderMeasure()
        var linked = Set<UInt64>()
        walk(path, onUnreadable: { _ in m.unreadable += 1 }) { e in
            // Hard links share one copy on disk, so count each only once.
            if !e.isDirectory {
                guard linked.insert(e.inode).inserted else { return .go }
                m.files += 1
                if e.modified > m.newest { m.newest = e.modified }
            }
            m.bytes += e.allocated
            return .go
        }
        return m
    }

    /// Names directly inside a folder, or nil if it cannot be read.
    public static func children(_ path: String) -> [String]? {
        try? FileManager.default.contentsOfDirectory(atPath: path)
    }
}
