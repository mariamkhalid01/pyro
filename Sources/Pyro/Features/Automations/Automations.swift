import AppKit
import Observation
import PyroCore

@MainActor @Observable
final class Automations {
    private(set) var routines: [Routine]
    private(set) var running: UUID?
    private(set) var stepIndex = 0
    private(set) var shortcuts: [String] = []
    @ObservationIgnored unowned var model: AppModel!
    @ObservationIgnored private let store = JSONStore<[Routine]>(name: "routines")
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var checked = Date()
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var queue: [(Routine, Bool)] = []

    init() { routines = store.load() ?? [] }

    /// Starts the schedule. Called once the app is ready.
    func activate() { checked = Date(); schedule(); fire(.pyroOpened) }

    func save(_ r: Routine) {
        if let i = routines.firstIndex(where: { $0.id == r.id }) { routines[i] = r } else { routines.append(r) }
        persist()
    }
    func remove(_ r: Routine) {
        routines.removeAll { $0.id == r.id }
        model.hotKeys.set(Self.hotKey(r), nil)
        persist()
    }
    func setEnabled(_ r: Routine, _ on: Bool) {
        if on, !confirmCleaning(r) { return }
        var r = r; r.enabled = on; save(r)
    }
    static func hotKey(_ r: Routine) -> String { "routine.\(r.id.uuidString)" }

    private func persist() { store.save(routines); schedule() }

    /// Cleaning unattended is agreed to here, once, with the details spelled out.
    func confirmCleaning(_ r: Routine) -> Bool {
        guard r.removesFiles, r.trigger != .manual else { return true }
        let kinds = Set(r.steps.flatMap { s -> [JunkKind] in if case .clean(let k) = s { return k }; return [] })
        let names = JunkKind.allCases.filter(kinds.contains).map { $0.title.lowercased() }.formatted(.list(type: .and))
        return Dialog.confirm("Let “\(r.name)” clean up by itself?",
                              "It will move \(names) to the Trash without asking each time. It skips apps that are open, tells you when it is done, and lists everything in Cleanup history so you can put it back.",
                              action: "Allow")
    }

    // MARK: Triggers

    func fire(_ trigger: RoutineTrigger) { for r in routines where r.enabled && r.trigger == trigger { run(r, unattended: true) } }

    private func schedule() {
        timer?.invalidate(); timer = nil
        let now = Date()
        guard let next = routines.compactMap({ $0.nextRun(after: now) }).min() else { return }
        let t = Timer(fire: next.addingTimeInterval(0.5), interval: 0, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }

    /// Runs whatever came due. Also called on wake, since timers do not fire during sleep.
    func check() {
        let now = Date()
        for r in routines where r.isDue(since: checked, now: now) { run(r, unattended: true) }
        checked = now
        schedule()
    }

    // MARK: Running

    func run(_ r: Routine, unattended: Bool = false) {
        guard running != r.id, !queue.contains(where: { $0.0.id == r.id }) else { return }
        queue.append((r, unattended))
        startNext()
    }

    func stop() { queue = []; task?.cancel() }

    private func startNext() {
        guard running == nil, !queue.isEmpty else { return }
        let (r, unattended) = queue.removeFirst()
        running = r.id; stepIndex = 0
        task = Task {
            var problems: [String] = []
            for (i, step) in r.steps.enumerated() {
                if Task.isCancelled { break }
                stepIndex = i
                if let p = await perform(step, r, unattended) { problems.append(p) }
            }
            if let i = routines.firstIndex(where: { $0.id == r.id }) { routines[i].lastRun = Date(); store.save(routines) }
            running = nil
            if !problems.isEmpty { Notifier.send(title: "“\(r.name)” had a problem", body: problems.joined(separator: " ")) }
            startNext()
        }
    }

    /// Returns a sentence describing what went wrong, if anything.
    private func perform(_ step: RoutineStep, _ r: Routine, _ unattended: Bool) async -> String? {
        switch step {
        case .open(let path):
            let full = (path as NSString).expandingTildeInPath
            guard FileManager.default.fileExists(atPath: full) else { return "\((path as NSString).lastPathComponent) is missing." }
            return NSWorkspace.shared.open(URL(fileURLWithPath: full)) ? nil : "\((path as NSString).lastPathComponent) could not be opened."
        case .website(let address):
            guard let url = LauncherItem(title: "", kind: .website, target: address).url() else { return "\(address) is not a web address." }
            return NSWorkspace.shared.open(url) ? nil : "\(address) could not be opened."
        case .focus(let minutes, let label): model.startFocus(.focus, minutes: minutes, label: label)
        case .action(let id):
            guard QuickActions.all(model).contains(where: { $0.id == id }) else { return "One of its actions no longer exists." }
            QuickActions.run(id, model)
        case .keepAwake(let minutes): model.keepAwake.start(minutes: minutes)
        case .wait(let seconds): try? await Task.sleep(for: .seconds(seconds))
        case .notify(let text): Notifier.send(title: r.name, body: text); model.companion.say(text)
        case .shortcut(let name):
            let out = await Task.detached { Shell.run("/usr/bin/shortcuts", ["run", name], timeout: 300) }.value
            return out?.status == 0 ? nil : "The shortcut “\(name)” did not finish."
        case .clean(let kinds): return await clean(Set(kinds).intersection(RoutineStep.cleanable), r, unattended)
        }
        return nil
    }

    private func clean(_ kinds: Set<JunkKind>, _ r: Routine, _ unattended: Bool) async -> String? {
        let open = JunkModel.runningApps()
        let report = await Task.detached(priority: .utility) { JunkScanner(running: open).scan() }.value
        let requests = (report?.items ?? []).filter { kinds.contains($0.kind) && !$0.inUse }.map { RemovalRequest(path: $0.path, bytes: $0.bytes, scope: .junk(root: $0.root)) }
        guard !requests.isEmpty else { return nil }
        let outcome: RemovalOutcome?
        if unattended { outcome = await model.cleanup.trashWithoutAsking(requests, source: r.name) }
        else { outcome = await model.cleanup.trash(requests, source: r.name, what: requests.count.counted("item")) }
        guard let outcome else { return nil }
        if unattended, !outcome.removed.isEmpty { Notifier.send(title: r.name, body: "Moved \(outcome.bytes.bytes) to the Trash. You can put it back from Cleanup history.") }
        return outcome.removed.isEmpty ? "Nothing could be cleaned." : nil
    }

    func loadShortcuts() {
        Task {
            let out = await Task.detached { Shell.run("/usr/bin/shortcuts", ["list"]) }.value
            shortcuts = (out?.text ?? "").split(separator: "\n").map(String.init).sorted()
        }
    }
}
