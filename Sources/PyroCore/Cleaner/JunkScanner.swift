import Foundation

public struct JunkItem: Identifiable, Hashable, Sendable {
    public var path: String
    public var kind: JunkKind
    /// The cleaner folder it was found in; checked again at removal.
    public var root: String
    public var name: String
    public var bytes: Int64
    public var files: Int
    public var modified: Date
    /// The app this cache belongs to is open, so it may be in use.
    public var inUse: Bool
    public var id: String { path }
}

public struct JunkReport: Sendable {
    public var items: [JunkItem] = []
    /// Folders macOS would not let Pyro open. Full Disk Access usually fixes this.
    public var blocked: [String] = []
    public init() {}

    public func items(_ kind: JunkKind) -> [JunkItem] { items.filter { $0.kind == kind } }
    public var kinds: [JunkKind] { JunkKind.allCases.filter { k in items.contains { $0.kind == k } } }
    public var bytes: Int64 { items.reduce(0) { $0 + $1.bytes } }
}

public struct JunkScanner: Sendable {
    let catalog: JunkCatalog
    let now: Date
    /// Bundle identifiers and names of apps that are open.
    let running: Set<String>

    public init(catalog: JunkCatalog = JunkCatalog(), now: Date = Date(), running: Set<String> = []) {
        self.catalog = catalog
        self.now = now
        self.running = Set(running.map { $0.lowercased() })
    }

    /// Returns nil if cancelled.
    public func scan(progress: (String) -> Void = { _ in }) -> JunkReport? {
        var report = JunkReport()
        for source in catalog.sources {
            if Task.isCancelled { return nil }
            guard FileManager.default.fileExists(atPath: source.folder) else { continue }
            guard let names = FileWalker.children(source.folder) else { report.blocked.append(source.folder); continue }
            for name in names.sorted() {
                if Task.isCancelled { return nil }
                if name == ".DS_Store" || name == ".localized" { continue }
                if source.kind == .appCaches, catalog.isExcludedCache(name) { continue }
                let path = (source.folder as NSString).appendingPathComponent(name)
                progress(path)
                guard let item = inspect(path, name: name, source: source) else { continue }
                report.items.append(item)
            }
        }
        if Task.isCancelled { return nil }
        report.items.sort { $0.bytes > $1.bytes }
        return report
    }

    private func inspect(_ path: String, name: String, source: JunkSource) -> JunkItem? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path) else { return nil }
        let type = attributes[.type] as? FileAttributeType
        // Links, sockets and pipes free nothing and may matter to a running program.
        guard type == .typeRegular || type == .typeDirectory else { return nil }
        if case .files(let extensions, _) = source.rule {
            guard type == .typeRegular, extensions.contains((name as NSString).pathExtension.lowercased()) else { return nil }
        }
        let m = FileWalker.measure(path)
        guard m.bytes > 0 else { return nil }
        let newest = m.files > 0 ? m.newest : (attributes[.modificationDate] as? Date ?? now)
        switch source.rule {
        case .children: break
        case .olderThan(let days), .files(_, let days):
            guard newest < now.addingTimeInterval(-Double(days) * 86400) else { return nil }
        }
        // A whole-folder cache belongs to the app it is named after.
        let keys = [name.lowercased(), source.owner?.lowercased()].compactMap { $0 }
        let inUse = (source.kind == .appCaches || source.kind == .browserCaches) && keys.contains { key in
            running.contains { key == $0 || key.hasPrefix($0 + ".") }
        }
        let title = source.owner.map { "\($0) · \(name)" } ?? name
        return JunkItem(path: path, kind: source.kind, root: source.folder, name: title, bytes: m.bytes, files: m.files, modified: newest, inUse: inUse)
    }
}
