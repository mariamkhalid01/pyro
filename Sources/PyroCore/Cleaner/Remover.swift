import Foundation

public struct RemovedItem: Codable, Hashable, Sendable {
    public var original: String
    /// Where it sits in the Trash. Nil when it was deleted for good.
    public var trashed: String?
    public var bytes: Int64
}

public struct RemovalFailure: Hashable, Sendable {
    public var path: String
    public var reason: String
    public init(path: String, reason: String) { self.path = path; self.reason = reason }
}

public struct RemovalOutcome: Sendable {
    public var removed: [RemovedItem] = []
    public var failed: [RemovalFailure] = []
    public var bytes: Int64 { removed.reduce(0) { $0 + $1.bytes } }
    public init() {}
}

public struct RemovalRequest: Sendable {
    public enum Scope: Sendable {
        /// Found by the cleaner inside this folder.
        case junk(root: String)
        /// Picked by the user.
        case chosen
    }
    public var path: String
    public var bytes: Int64
    public var scope: Scope
    public init(path: String, bytes: Int64, scope: Scope) { self.path = path; self.bytes = bytes; self.scope = scope }
}

/// Removes files after checking each one against the safety policy.
public struct Remover: Sendable {
    public typealias Trash = @Sendable (URL) throws -> URL?
    let policy: SafetyPolicy
    let trash: Trash

    public init(policy: SafetyPolicy = SafetyPolicy(), trash: @escaping Trash = Remover.systemTrash) {
        self.policy = policy
        self.trash = trash
    }

    public static let systemTrash: Trash = { url in
        var result: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &result)
        return result as URL?
    }

    public func moveToTrash(_ requests: [RemovalRequest], progress: (Int) -> Void = { _ in }) -> RemovalOutcome {
        perform(requests, progress: progress) { request in
            try check(request)
            return try trash(URL(fileURLWithPath: request.path))?.path
        }
    }

    /// Deletes for good. Accepts only things already inside the user's Trash.
    public func emptyFromTrash(_ requests: [RemovalRequest], progress: (Int) -> Void = { _ in }) -> RemovalOutcome {
        perform(requests, progress: progress) { request in
            try policy.check(request.path, inside: policy.home + "/.Trash")
            try FileManager.default.removeItem(atPath: request.path)
            return nil
        }
    }

    private func check(_ r: RemovalRequest) throws {
        switch r.scope {
        case .junk(let root): try policy.check(r.path, inside: root)
        case .chosen: try policy.checkUserChoice(r.path)
        }
    }

    private func perform(_ requests: [RemovalRequest], progress: (Int) -> Void, action: (RemovalRequest) throws -> String?) -> RemovalOutcome {
        var outcome = RemovalOutcome()
        for (index, r) in requests.enumerated() {
            if Task.isCancelled { break }
            do {
                let trashed = try action(r)
                outcome.removed.append(RemovedItem(original: r.path, trashed: trashed, bytes: r.bytes))
            } catch {
                outcome.failed.append(RemovalFailure(path: r.path, reason: error.localizedDescription))
            }
            progress(index + 1)
        }
        return outcome
    }
}

public struct CleanupRecord: Codable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    /// What the user was doing, such as "Junk cleanup".
    public var source: String
    public var items: [RemovedItem]
    public var permanent: Bool

    public init(id: UUID = UUID(), date: Date, source: String, items: [RemovedItem], permanent: Bool) {
        self.id = id; self.date = date; self.source = source; self.items = items; self.permanent = permanent
    }
    public var bytes: Int64 { items.reduce(0) { $0 + $1.bytes } }
}

public enum RestoreError: Error, Equatable, LocalizedError {
    case notInTrash, occupied
    public var errorDescription: String? {
        switch self {
        case .notInTrash: return "It is no longer in the Trash, or Pyro cannot see inside the Trash."
        case .occupied: return "Something else now has that name in the original folder."
        }
    }
}

public enum Restorer {
    /// Moves one item from the Trash back to where it was. Never overwrites.
    public static func restore(_ item: RemovedItem) throws {
        let fm = FileManager.default
        guard let trashed = item.trashed, fm.fileExists(atPath: trashed) else { throw RestoreError.notInTrash }
        guard !fm.fileExists(atPath: item.original) else { throw RestoreError.occupied }
        try fm.createDirectory(atPath: (item.original as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try fm.moveItem(atPath: trashed, toPath: item.original)
    }
}
