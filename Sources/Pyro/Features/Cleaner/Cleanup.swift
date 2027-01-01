import AppKit
import Observation
import PyroCore

/// Every removal in the app goes through here, so each one is confirmed, checked and recorded.
@MainActor @Observable
final class Cleanup {
    private(set) var history: [CleanupRecord]
    private(set) var working = false
    private(set) var done = 0
    private(set) var total = 0
    @ObservationIgnored private let store = JSONStore<[CleanupRecord]>(name: "cleanup-history")
    @ObservationIgnored private let remover = Remover()
    /// Called with the bytes cleaned after a successful cleanup.
    @ObservationIgnored var onCleaned: ((Int64) -> Void)?

    init() { history = store.load() ?? [] }

    /// Asks, then moves to the Trash. Returns nil if the user said no.
    func trash(_ requests: [RemovalRequest], source: String, what: String, note: String = "") async -> RemovalOutcome? {
        guard !requests.isEmpty, !working else { return nil }
        let bytes = requests.reduce(0) { $0 + $1.bytes }
        let message = "\(what), \(bytes.bytes) in total. You can put things back from Cleanup history. The space is freed when you empty the Trash."
        guard Dialog.confirm("Move to the Trash?", note.isEmpty ? message : message + "\n\n" + note, action: "Move to Trash", destructive: true) else { return nil }
        return await perform(requests, source: source, permanent: false)
    }

    /// For automations the user set up in advance and confirmed then.
    func trashWithoutAsking(_ requests: [RemovalRequest], source: String) async -> RemovalOutcome {
        await perform(requests, source: source, permanent: false)
    }

    func emptyTrash(_ requests: [RemovalRequest]) async -> RemovalOutcome? {
        guard !requests.isEmpty, !working else { return nil }
        let bytes = requests.reduce(0) { $0 + $1.bytes }
        guard Dialog.confirm("Permanently delete \(requests.count) item\(requests.count == 1 ? "" : "s") from the Trash?",
                             "This frees \(bytes.bytes) and cannot be undone.", action: "Delete permanently", destructive: true) else { return nil }
        return await perform(requests, source: "Emptied Trash", permanent: true)
    }

    private func perform(_ requests: [RemovalRequest], source: String, permanent: Bool) async -> RemovalOutcome {
        working = true; done = 0; total = requests.count
        defer { working = false }
        let remover = self.remover
        let progress: @Sendable (Int) -> Void = { n in Task { @MainActor [weak self] in self?.done = n } }
        let outcome = await Task.detached(priority: .userInitiated) {
            permanent ? remover.emptyFromTrash(requests, progress: progress) : remover.moveToTrash(requests, progress: progress)
        }.value
        if !outcome.removed.isEmpty {
            history.insert(CleanupRecord(date: Date(), source: source, items: outcome.removed, permanent: permanent), at: 0)
            history = Array(history.prefix(200))
            store.save(history)
            onCleaned?(outcome.bytes)
        }
        return outcome
    }

    /// Puts everything from one cleanup back. Returns problems, if any.
    func restore(_ record: CleanupRecord) -> [RemovalFailure] {
        var failures: [RemovalFailure] = [], left: [RemovedItem] = []
        for item in record.items {
            do { try Restorer.restore(item) } catch {
                failures.append(RemovalFailure(path: item.original, reason: error.localizedDescription))
                left.append(item)
            }
        }
        if let i = history.firstIndex(where: { $0.id == record.id }) {
            if left.isEmpty { history.remove(at: i) } else { history[i].items = left }
            store.save(history)
        }
        return failures
    }

    func clearHistory() { history = []; store.save(history) }
}

enum Finder {
    @MainActor static func reveal(_ path: String) { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)]) }
    @MainActor static func openTrash() { NSWorkspace.shared.open(URL(fileURLWithPath: NSHomeDirectory() + "/.Trash")) }

    /// Shortens the home folder to "~".
    static func pretty(_ path: String) -> String { (path as NSString).abbreviatingWithTildeInPath }
}
