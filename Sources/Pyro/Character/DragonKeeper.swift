import Observation
import PyroCore

/// Remembers what Pyro has earned and what he is wearing.
@MainActor @Observable
final class DragonKeeper {
    private(set) var record: DragonRecord
    @ObservationIgnored private let store = JSONStore<DragonRecord>(name: "dragons")
    private let focus: FocusController

    init(focus: FocusController) {
        self.focus = focus
        record = store.load() ?? DragonRecord()
        Wardrobe.shared.worn = worn
    }

    var progress: DragonProgress { record.progress(history: focus.stats.totalCompleted) }
    /// Earned, but not looked at yet.
    var new: [Accessory] { record.new(history: focus.stats.totalCompleted) }
    /// Only what has really been earned counts, whatever the file says.
    var worn: Set<Accessory> { record.worn.filter(progress.has) }

    func putOn(_ item: Accessory) { guard progress.has(item) else { return }; change { $0.putOn(item) } }
    func takeOff(_ item: Accessory) { change { $0.takeOff(item) } }
    func seeAll() { guard !new.isEmpty else { return }; let n = focus.stats.totalCompleted; change { $0.see(history: n) } }
    func keep(_ found: Set<Treasure>) { var r = record; if r.keep(found) { change { _ = $0.keep(found) } } }

    /// Clears the focus history but keeps every session counted towards the accessories.
    func clearHistory() {
        let total = progress.sessions
        change { $0.carried = total }
        focus.clearHistory()
    }

    private func change(_ edit: (inout DragonRecord) -> Void) {
        edit(&record)
        store.save(record)
        if Wardrobe.shared.worn != worn { Wardrobe.shared.worn = worn }
    }
}
