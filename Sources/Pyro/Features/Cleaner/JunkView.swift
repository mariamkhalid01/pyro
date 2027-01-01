import AppKit
import SwiftUI
import PyroCore

@MainActor @Observable
final class JunkModel {
    let scan = Scan<JunkReport>()
    var selected: Set<String> = []
    var expanded: Set<JunkKind> = []
    var lastOutcome: RemovalOutcome?

    init() { scan.onDone = { [unowned self] in selectDefaults($0) } }

    static func runningApps() -> Set<String> {
        Set(NSWorkspace.shared.runningApplications.flatMap { [$0.bundleIdentifier, $0.localizedName] }.compactMap { $0 })
    }

    func start() {
        lastOutcome = nil
        let running = Self.runningApps()
        scan.run { report in JunkScanner(running: running).scan(progress: report) }
    }

    func selectDefaults(_ report: JunkReport) {
        selected = Set(report.items.filter { $0.kind.selectedByDefault && !$0.inUse }.map(\.id))
    }

    func toggle(_ items: [JunkItem], on: Bool) {
        let ids = items.map(\.id)
        if on { selected.formUnion(ids) } else { selected.subtract(ids) }
    }

    func clean(_ cleanup: Cleanup) async {
        guard let report = scan.value else { return }
        let chosen = report.items.filter { selected.contains($0.id) }
        // Emptying the Trash is permanent, so it is always its own step with its own question.
        let binned = chosen.filter { $0.kind == .trash }, rest = chosen.filter { $0.kind != .trash }
        var total = RemovalOutcome()
        if !binned.isEmpty, let o = await cleanup.emptyTrash(binned.map { .init(path: $0.path, bytes: $0.bytes, scope: .junk(root: $0.root)) }) {
            total.removed += o.removed; total.failed += o.failed
        }
        if !rest.isEmpty {
            let open = rest.filter(\.inUse).count
            let note = open > 0 ? "\(open) of these belong\(open == 1 ? "s" : "") to an app that is open. Quit it first to be safe." : ""
            if let o = await cleanup.trash(rest.map { .init(path: $0.path, bytes: $0.bytes, scope: .junk(root: $0.root)) }, source: "Junk cleanup", what: "\(rest.count) item\(rest.count == 1 ? "" : "s")", note: note) {
                total.removed += o.removed; total.failed += o.failed
            }
        }
        guard !total.removed.isEmpty || !total.failed.isEmpty else { return }
        let gone = Set(total.removed.map(\.original))
        var updated = report
        updated.items.removeAll { gone.contains($0.path) }
        selected.subtract(gone)
        lastOutcome = total
        scan.update(updated)
    }
}

struct JunkView: View {
    @Environment(AppModel.self) private var model
    private var junk: JunkModel { model.junk }

    var body: some View {
        FixedPage(title: "Junk cleaner", subtitle: "Finds files that are safe to remove. You choose what goes.") {
            if case .done = junk.scan.state { Button("Scan again") { junk.start() } }
        } content: {
            switch junk.scan.state {
            case .idle:
                EmptyState(title: "Let's see what's piled up", message: "Pyro looks in cache, log and temporary folders. Nothing is removed until you review it.") {
                    Button("Scan for junk") { junk.start() }.buttonStyle(.ember).padding(.top, 6)
                }
            case .running:
                ScanningState(title: "Looking for junk", detail: Finder.pretty(junk.scan.detail)) { junk.scan.cancel() }
            case .failed(let message):
                EmptyState(art: "sleeping", title: "The scan stopped", message: message) { Button("Try again") { junk.start() } }
            case .done(let report):
                results(report)
            }
        }
    }

    @ViewBuilder private func results(_ report: JunkReport) -> some View {
        VStack(spacing: 0) {
            if report.items.isEmpty && report.blocked.isEmpty {
                EmptyState(title: "All clean", message: "There is nothing worth removing right now.") { EmptyView() }
            } else {
                List {
                    if let outcome = junk.lastOutcome { OutcomeNote(outcome: outcome).listRowSeparator(.hidden) }
                    if !report.blocked.isEmpty { BlockedNote(paths: report.blocked).listRowSeparator(.hidden) }
                    ForEach(report.kinds) { kind in category(kind, report.items(kind)) }
                }
                .listStyle(.inset)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, Design.gutter - 16)
            }
            let chosen = report.items.filter { junk.selected.contains($0.id) }
            ActionBar(text: chosen.isEmpty ? "\(report.bytes.bytes) found" : "\(chosen.reduce(0) { $0 + $1.bytes }.bytes) selected of \(report.bytes.bytes)",
                      progress: model.cleanup.working ? Double(model.cleanup.done) / Double(max(1, model.cleanup.total)) : nil) {
                Button(chosen.contains { $0.kind == .trash } && chosen.allSatisfy { $0.kind == .trash } ? "Empty Trash…" : "Clean up…") { Task { await junk.clean(model.cleanup) } }
                    .buttonStyle(.ember).disabled(chosen.isEmpty || model.cleanup.working)
            }
        }
    }

    private func category(_ kind: JunkKind, _ items: [JunkItem]) -> some View {
        let count = items.filter { junk.selected.contains($0.id) }.count
        let open = Binding(get: { junk.expanded.contains(kind) }, set: { if $0 { junk.expanded.insert(kind) } else { junk.expanded.remove(kind) } })
        return DisclosureGroup(isExpanded: open) {
            ForEach(items) { item in
                HStack(spacing: 10) {
                    Toggle(item.name, isOn: Binding(get: { junk.selected.contains(item.id) }, set: { junk.toggle([item], on: $0) })).labelsHidden()
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name).lineLimit(1).truncationMode(.middle)
                        if item.inUse { Text("App is open").font(.system(size: 11)).foregroundStyle(Design.warning) }
                    }
                    Spacer()
                    Text(item.files == 1 ? "1 file" : "\(item.files) files").foregroundStyle(Design.soft)
                    Text(item.bytes.bytes).monospacedDigit().frame(width: 76, alignment: .trailing)
                }
                .font(.system(size: 12))
                .help(item.path)
                .contextMenu { Button("Show in Finder") { Finder.reveal(item.path) } }
            }
        } label: {
            HStack(spacing: 12) {
                MixedCheckbox(state: count == 0 ? .off : count == items.count ? .on : .mixed, label: kind.title) { junk.toggle(items, on: $0) }
                Image(systemName: kind.symbol).font(.system(size: 15)).foregroundStyle(Design.soft).frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title).font(.system(size: 13, weight: .medium))
                    Text(kind.explanation).font(.system(size: 11)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 16)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(items.reduce(0) { $0 + $1.bytes }.bytes).font(.system(size: 13, weight: .medium)).monospacedDigit()
                    Text("\(items.reduce(0) { $0 + $1.files }.formatted()) files").font(.system(size: 11)).foregroundStyle(Design.soft)
                }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .onTapGesture { open.wrappedValue.toggle() }
        }
    }
}

/// A checkbox that can show "some of them", which SwiftUI's toggle cannot do for a plain set.
struct MixedCheckbox: NSViewRepresentable {
    let state: NSControl.StateValue
    let label: String
    let change: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context: Context) -> NSButton {
        let b = NSButton(checkboxWithTitle: "", target: context.coordinator, action: #selector(Coordinator.clicked))
        b.allowsMixedState = true
        b.setContentHuggingPriority(.required, for: .horizontal)
        return b
    }
    func updateNSView(_ b: NSButton, context: Context) {
        b.state = state
        b.setAccessibilityLabel(label)
        context.coordinator.turnOn = state != .on
        context.coordinator.change = change
    }
    @MainActor final class Coordinator: NSObject {
        var turnOn = true
        var change: (Bool) -> Void = { _ in }
        @objc func clicked() { change(turnOn) }
    }
}

/// The strip along the bottom of a results page.
struct ActionBar<Content: View>: View {
    let text: String
    var progress: Double?
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 12) {
            Text(text).font(.system(size: 13, weight: .medium)).monospacedDigit()
            if let progress { ProgressView(value: progress).frame(width: 140) }
            Spacer()
            content
        }
        .padding(.horizontal, Design.gutter).padding(.vertical, 14)
        .background(Design.deep)
        .overlay(alignment: .top) { Rectangle().fill(Design.hairline).frame(height: 1) }
    }
}

struct OutcomeNote: View {
    let outcome: RemovalOutcome
    @State private var showing = false
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(outcome.removed.isEmpty ? "Nothing was removed" : "Cleaned \(outcome.bytes.bytes)", systemImage: outcome.removed.isEmpty ? "info.circle" : "checkmark.circle.fill")
                    .foregroundStyle(outcome.removed.isEmpty ? Color.secondary : Design.good)
                Spacer()
                if outcome.removed.contains(where: { $0.trashed != nil }) { Button("Open Trash") { Finder.openTrash() }.controlSize(.small) }
            }
            if !outcome.failed.isEmpty {
                DisclosureGroup("\(outcome.failed.count) could not be removed", isExpanded: $showing) {
                    ForEach(outcome.failed, id: \.self) { f in
                        Text("\(Finder.pretty(f.path)): \(f.reason)").foregroundStyle(Design.soft).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .font(.system(size: 11))
            }
        }
        .font(.system(size: 13, weight: .medium))
        .padding(12)
        .background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
    }
}

/// Says plainly what a scan could not see, and how to fix it.
struct BlockedNote: View {
    let paths: [String]
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock").foregroundStyle(Design.warning)
            VStack(alignment: .leading, spacing: 2) {
                Text("macOS kept \(paths.count) folder\(paths.count == 1 ? "" : "s") private").font(.system(size: 13, weight: .medium))
                Text(paths.prefix(3).map(Finder.pretty).joined(separator: ", ") + (paths.count > 3 ? " and more" : "") + ". Turn on Full Disk Access for Pyro to include them, then reopen Pyro.")
                    .font(.system(size: 11)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button("Open Settings") { SystemSettings.fullDisk.open() }.controlSize(.small)
        }
        .padding(12)
        .background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
    }
}
