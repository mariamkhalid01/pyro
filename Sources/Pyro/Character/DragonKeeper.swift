import Observation
import PyroCore

/// Remembers which dragons have been earned and met.
@MainActor @Observable
final class DragonKeeper {
    private(set) var record: DragonRecord
    @ObservationIgnored private let store = JSONStore<DragonRecord>(name: "dragons")
    private let focus: FocusController

    init(focus: FocusController) {
        self.focus = focus
        if let saved = store.load() { record = saved } else {
            record = .upgrading(history: focus.stats.totalCompleted)
            store.save(record)
        }
    }

    var progress: DragonProgress { record.progress(history: focus.stats.totalCompleted) }
    /// Eggs that are ready but have not been opened.
    var waiting: [DragonLook] { record.waiting(history: focus.stats.totalCompleted) }

    func meet(_ look: DragonLook) { guard progress.has(look) else { return }; record.met.insert(look); store.save(record) }

    func keep(_ found: Set<Treasure>) { if record.keep(found) { store.save(record) } }

    /// Clears the focus history but keeps every session counted towards the dragons.
    func clearHistory() {
        record.carried = progress.sessions
        store.save(record)
        focus.clearHistory()
    }
}
