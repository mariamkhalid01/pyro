import AppKit
import SwiftUI
import PyroCore

@MainActor @Observable
final class UninstallerModel {
    let list = Scan<[InstalledApp]>()
    let details = Scan<Details>()
    var sizes: [String: Int64] = [:]
    var chosen: InstalledApp?
    var selected: Set<String> = []
    var search = ""
    var outcome: RemovalOutcome?
    @ObservationIgnored private var sizing: Task<Void, Never>?

    struct Details: Sendable { var app: InstalledApp; var appBytes: Int64; var files: [AppFile] }

    init() {
        list.onDone = { [unowned self] in measure($0) }
        details.onDone = { [unowned self] d in selected = Set([d.app.path] + d.files.filter { $0.confidence == .certain }.map(\.path)) }
    }

    func load() {
        let own = Bundle.main.bundleIdentifier
        list.run { _ in AppInventory().apps().filter { $0.bundleID != own } }
    }

    private func measure(_ apps: [InstalledApp]) {
        sizing?.cancel()
        sizing = Task {
            for app in apps where sizes[app.path] == nil {
                let bytes = await Task.detached(priority: .utility) { FileWalker.measure(app.path).bytes }.value
                if Task.isCancelled { return }
                sizes[app.path] = bytes
            }
        }
    }

    func choose(_ app: InstalledApp) {
        chosen = app; selected = []; outcome = nil
        let all = list.value ?? []
        details.run { _ in Details(app: app, appBytes: FileWalker.measure(app.path).bytes, files: AppInventory().leftovers(of: app, others: all)) }
    }

    func uninstall(_ d: Details, _ cleanup: Cleanup) async {
        let running = NSWorkspace.shared.runningApplications.filter { $0.bundleIdentifier == d.app.bundleID }
        if !running.isEmpty {
            guard Dialog.confirm("Quit \(d.app.name) first?", "It is open. Save your work before continuing.", action: "Quit \(d.app.name)") else { return }
            running.forEach { $0.terminate() }
            for _ in 0..<50 where running.contains(where: { !$0.isTerminated }) { try? await Task.sleep(for: .milliseconds(100)) }
            guard running.allSatisfy(\.isTerminated) else { Dialog.inform("\(d.app.name) is still open", "Close it, then try again."); return }
        }
        var requests = d.files.filter { selected.contains($0.path) }.map { RemovalRequest(path: $0.path, bytes: $0.bytes, scope: .chosen) }
        if selected.contains(d.app.path) { requests.insert(.init(path: d.app.path, bytes: d.appBytes, scope: .chosen), at: 0) }
        guard let o = await cleanup.trash(requests, source: "Uninstalled \(d.app.name)", what: "\(d.app.name) and its selected files, \(requests.count) item\(requests.count == 1 ? "" : "s")") else { return }
        let gone = Set(o.removed.map(\.original))
        if gone.contains(d.app.path) {
            if let apps = list.value { list.update(apps.filter { $0.path != d.app.path }) }
            chosen = nil; details.reset()
        } else { choose(d.app) }
        outcome = o
    }
}

struct UninstallerView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var un = model.uninstaller
        FixedPage(title: "Uninstaller", subtitle: "Remove an app together with the files it left in your Library.") {
            TextField("Search apps", text: $un.search).textFieldStyle(.roundedBorder).frame(width: 180)
        } content: {
            switch un.list.state {
            case .idle, .running: ScanningState(title: "Finding your apps", detail: "") { un.list.cancel() }
            case .failed(let m): EmptyState(art: "sleeping", title: "Could not list apps", message: m) { Button("Try again") { un.load() } }
            case .done(let apps):
                HSplitView {
                    List(selection: Binding(get: { un.chosen?.id }, set: { id in if let a = apps.first(where: { $0.id == id }) { un.choose(a) } })) {
                        ForEach(apps.filter { un.search.isEmpty || $0.name.localizedCaseInsensitiveContains(un.search) }) { app in
                            HStack(spacing: 10) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: app.path)).resizable().frame(width: 26, height: 26)
                                Text(app.name).lineLimit(1)
                                Spacer()
                                Text(un.sizes[app.path]?.bytes ?? "").foregroundStyle(.secondary).monospacedDigit().font(.system(size: 12))
                            }
                            .tag(app.id).padding(.vertical, 2)
                        }
                    }
                    .listStyle(.inset).scrollContentBackground(.hidden).frame(minWidth: 250, idealWidth: 300, maxWidth: 380)
                    detail.frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .task { if un.list.value == nil { un.load() } }
    }

    @ViewBuilder private var detail: some View {
        let un = model.uninstaller
        switch un.details.state {
        case .running: ScanningState(title: "Finding related files", detail: "") { un.details.cancel() }
        case .done(let d): files(d)
        default:
            VStack {
                if let o = un.outcome { OutcomeNote(outcome: o).padding(20) }
                EmptyState(title: "Choose an app", message: "You will see every file before anything is removed. Apps that came with macOS are not listed.") { EmptyView() }
            }
        }
    }

    private func files(_ d: UninstallerModel.Details) -> some View {
        let un = model.uninstaller
        let total = (un.selected.contains(d.app.path) ? d.appBytes : 0) + d.files.filter { un.selected.contains($0.path) }.reduce(0) { $0 + $1.bytes }
        return VStack(spacing: 0) {
            List {
                if let o = un.outcome { OutcomeNote(outcome: o).listRowSeparator(.hidden) }
                Section("Application") { line(d.app.path, "Version \(d.app.version.isEmpty ? "unknown" : d.app.version)", d.appBytes) }
                let sure = d.files.filter { $0.confidence == .certain }, maybe = d.files.filter { $0.confidence == .possible }
                if !sure.isEmpty { Section("Its files") { ForEach(sure) { line($0.path, $0.what, $0.bytes) } } }
                if !maybe.isEmpty { Section("Possibly related, check before selecting") { ForEach(maybe) { line($0.path, $0.what, $0.bytes) } } }
                if d.files.isEmpty { Text("No other files found in your Library.").foregroundStyle(.secondary).font(.system(size: 12)) }
            }
            .listStyle(.inset).scrollContentBackground(.hidden)
            ActionBar(text: "\(un.selected.count) selected, \(total.bytes)") {
                Button("Uninstall…") { Task { await un.uninstall(d, model.cleanup) } }.buttonStyle(.ember).disabled(un.selected.isEmpty || model.cleanup.working)
            }
        }
    }

    private func line(_ path: String, _ what: String, _ bytes: Int64) -> some View {
        let un = model.uninstaller
        return HStack(spacing: 10) {
            Toggle((path as NSString).lastPathComponent, isOn: Binding(get: { un.selected.contains(path) }, set: { if $0 { un.selected.insert(path) } else { un.selected.remove(path) } })).labelsHidden()
            VStack(alignment: .leading, spacing: 1) {
                Text((path as NSString).lastPathComponent).lineLimit(1).truncationMode(.middle)
                Text(what).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Text(bytes.bytes).monospacedDigit().foregroundStyle(.secondary)
        }
        .font(.system(size: 13)).help(Finder.pretty(path))
        .contextMenu { Button("Show in Finder") { Finder.reveal(path) } }
    }
}
