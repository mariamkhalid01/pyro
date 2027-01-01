import Foundation

public enum FileCategory: String, CaseIterable, Identifiable, Sendable {
    case video, audio, image, archive, document, app, other
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .video: return "Video"
        case .audio: return "Audio"
        case .image: return "Images"
        case .archive: return "Archives and disk images"
        case .document: return "Documents"
        case .app: return "Apps"
        case .other: return "Other"
        }
    }

    public var symbol: String {
        switch self {
        case .video: return "film"
        case .audio: return "waveform"
        case .image: return "photo"
        case .archive: return "shippingbox"
        case .document: return "doc.text"
        case .app: return "app"
        case .other: return "doc"
        }
    }

    private static let table: [FileCategory: Set<String>] = [
        .video: ["mp4", "mov", "mkv", "avi", "m4v", "webm", "wmv", "mpg", "mpeg", "ts", "flv", "prproj"],
        .audio: ["mp3", "wav", "aiff", "aif", "flac", "m4a", "aac", "ogg", "caf", "alac"],
        .image: ["jpg", "jpeg", "png", "heic", "tif", "tiff", "gif", "raw", "cr2", "cr3", "nef", "arw", "dng", "psd", "ai", "svg", "webp"],
        .archive: ["zip", "dmg", "iso", "tar", "gz", "tgz", "bz2", "xz", "7z", "rar", "pkg", "xip", "zst"],
        .document: ["pdf", "doc", "docx", "ppt", "pptx", "xls", "xlsx", "pages", "numbers", "key", "epub", "txt", "csv", "md", "rtf"],
        .app: ["app"],
    ]

    public static func of(_ path: String) -> FileCategory {
        let ext = (path as NSString).pathExtension.lowercased()
        return table.first { $0.value.contains(ext) }?.key ?? .other
    }
}

public struct FoundFile: Identifiable, Hashable, Sendable {
    public var path: String
    public var bytes: Int64
    public var modified: Date
    public var id: String { path }
    public var name: String { (path as NSString).lastPathComponent }
    public var category: FileCategory { .of(path) }
    public init(path: String, bytes: Int64, modified: Date) { self.path = path; self.bytes = bytes; self.modified = modified }
}

public struct FileFilter: Equatable, Sendable {
    public var minimumBytes: Int64 = 100_000_000
    public var category: FileCategory?
    /// Only files unchanged for at least this many days.
    public var untouchedDays = 0
    public init() {}

    public func matches(_ f: FoundFile, now: Date) -> Bool {
        f.bytes >= minimumBytes
            && (category == nil || f.category == category)
            && (untouchedDays == 0 || f.modified < now.addingTimeInterval(-Double(untouchedDays) * 86400))
    }
}

public enum LargeFileFinder {
    /// Files of at least `minimum` bytes, largest first. Skips the Library, the Trash and the insides of packages,
    /// where files belong to apps rather than to the user. Returns nil if cancelled.
    public static func find(in root: String, minimum: Int64, progress: (String) -> Void = { _ in }) -> [FoundFile]? {
        var found: [FoundFile] = []
        FileWalker.walk(root) { e in
            if e.isDirectory {
                if e.path != root, UserFiles.shouldSkip(e.path, root: root) { return .skipFolder }
                progress(e.path)
            } else if !e.isSymlink, !e.inCloudOnly, e.allocated >= minimum {
                found.append(FoundFile(path: e.path, bytes: e.allocated, modified: e.modified))
            }
            return .go
        }
        return Task.isCancelled ? nil : found.sorted { $0.bytes > $1.bytes }
    }
}

enum UserFiles {
    private static let skippedNames: Set<String> = ["node_modules", ".git", ".Trash", "DerivedData"]

    static func shouldSkip(_ path: String, root: String) -> Bool {
        let name = (path as NSString).lastPathComponent
        if skippedNames.contains(name) || name.hasPrefix(".") { return true }
        if path == (root as NSString).appendingPathComponent("Library") { return true }
        return StorageScanner.packages.contains((name as NSString).pathExtension.lowercased())
    }
}
