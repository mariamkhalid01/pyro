import CoreGraphics
import Foundation

public struct VolumeSpace: Equatable, Sendable {
    public var total: Int64
    /// What macOS says can be used, counting space it would clear on demand.
    public var available: Int64
    public var used: Int64 { max(0, total - available) }
    public var usedFraction: Double { total > 0 ? Double(used) / Double(total) : 0 }

    public init(total: Int64, available: Int64) { self.total = total; self.available = available }

    public static func startup() -> VolumeSpace? {
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey]
        guard let v = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: keys), let total = v.volumeTotalCapacity else { return nil }
        let important = v.volumeAvailableCapacityForImportantUsage ?? 0
        return VolumeSpace(total: Int64(total), available: important > 0 ? important : Int64(v.volumeAvailableCapacity ?? 0))
    }
}

/// One folder or file in a storage scan.
public final class StorageNode: Identifiable, @unchecked Sendable {
    public let name: String
    public let path: String
    public let isFolder: Bool
    public fileprivate(set) var bytes: Int64 = 0
    public fileprivate(set) var files = 0
    /// Largest first. Things too small to matter are only counted in `smallBytes`.
    public fileprivate(set) var children: [StorageNode] = []
    public fileprivate(set) var smallBytes: Int64 = 0
    public var id: String { path }

    init(name: String, path: String, isFolder: Bool) { self.name = name; self.path = path; self.isFolder = isFolder }

    /// Apps and libraries look like one file in Finder, so they are treated that way here.
    public var isPackage: Bool { isFolder && StorageScanner.packages.contains((name as NSString).pathExtension.lowercased()) }
    public var canOpen: Bool { isFolder && !isPackage && !children.isEmpty }

    /// Takes a removed item out and corrects every total above it. Returns the bytes removed.
    @discardableResult
    public func remove(_ target: String) -> Int64 {
        for (i, child) in children.enumerated() {
            if child.path == target {
                children.remove(at: i); bytes -= child.bytes; files -= child.files
                return child.bytes
            }
            if target.hasPrefix(child.path + "/") {
                let before = child.files
                let gone = child.remove(target)
                bytes -= gone; files -= before - child.files
                children.sort { $0.bytes > $1.bytes }
                return gone
            }
        }
        return 0
    }
}

public struct StorageReport: Sendable {
    public var root: StorageNode
    public var blocked: [String]
}

public enum StorageScanner {
    static let packages: Set<String> = ["app", "photoslibrary", "framework", "bundle", "musiclibrary", "tvlibrary", "imovielibrary", "fcpbundle", "logicx", "band", "xcodeproj", "sparsebundle", "rtfd"]

    /// Measures everything under `path` in one pass. Returns nil if cancelled.
    /// - Parameter smallest: items below this size are folded together.
    public static func scan(_ path: String, smallest: Int64 = 1_000_000, progress: (String) -> Void = { _ in }) -> StorageReport? {
        let root = StorageNode(name: (path as NSString).lastPathComponent, path: path, isFolder: true)
        var stack = [root]
        var blocked: [String] = []
        var linked = Set<UInt64>()

        func close() {
            let node = stack.removeLast()
            node.children.sort { $0.bytes > $1.bytes }
            guard let parent = stack.last else { return }
            parent.bytes += node.bytes
            parent.files += node.files
            if node.bytes >= smallest { parent.children.append(node) } else { parent.smallBytes += node.bytes }
        }

        FileWalker.walk(path, onUnreadable: { blocked.append($0); if stack.count > 1, stack.last?.path == $0 { close() } }, leave: { _ in
            if stack.count > 1 { close() }
        }) { e in
            if e.path == path { root.bytes += e.allocated; return .go }
            let name = (e.path as NSString).lastPathComponent
            if e.isDirectory {
                let node = StorageNode(name: name, path: e.path, isFolder: true)
                node.bytes = e.allocated
                stack.append(node)
                if stack.count < 6 { progress(e.path) }
            } else if linked.insert(e.inode).inserted {
                let parent = stack[stack.count - 1]
                parent.bytes += e.allocated
                parent.files += 1
                if e.allocated >= smallest {
                    let node = StorageNode(name: name, path: e.path, isFolder: false)
                    node.bytes = e.allocated; node.files = 1
                    parent.children.append(node)
                } else {
                    parent.smallBytes += e.allocated
                }
            }
            return .go
        }
        if Task.isCancelled { return nil }
        while stack.count > 1 { close() }
        root.children.sort { $0.bytes > $1.bytes }
        return StorageReport(root: root, blocked: blocked)
    }
}

/// Lays rectangles out so their areas match their values and they stay close to square.
public enum Treemap {
    public static func layout(_ values: [Double], in rect: CGRect) -> [CGRect] {
        let total = values.reduce(0, +)
        guard total > 0, rect.width > 0, rect.height > 0 else { return values.map { _ in .zero } }
        let scale = Double(rect.width * rect.height) / total
        let areas = values.map { $0 * scale }
        var out: [CGRect] = [], free = rect, i = 0
        while i < areas.count {
            let side = Double(min(free.width, free.height))
            var row = [areas[i]], sum = areas[i]
            func worst(_ sum: Double, _ low: Double, _ high: Double) -> Double {
                guard sum > 0, low > 0 else { return .infinity }
                return max(side * side * high / (sum * sum), sum * sum / (side * side * low))
            }
            while i + row.count < areas.count {
                let next = areas[i + row.count]
                if worst(sum + next, min(row.min()!, next), max(row.max()!, next)) > worst(sum, row.min()!, row.max()!) { break }
                row.append(next); sum += next
            }
            let depth = side > 0 ? sum / side : 0
            var offset = 0.0
            for a in row {
                let length = depth > 0 ? a / depth : 0
                out.append(free.width >= free.height
                    ? CGRect(x: free.minX, y: free.minY + offset, width: depth, height: length)
                    : CGRect(x: free.minX + offset, y: free.minY, width: length, height: depth))
                offset += length
            }
            if free.width >= free.height { free = CGRect(x: free.minX + depth, y: free.minY, width: max(0, free.width - depth), height: free.height) }
            else { free = CGRect(x: free.minX, y: free.minY + depth, width: free.width, height: max(0, free.height - depth)) }
            i += row.count
        }
        return out
    }
}
