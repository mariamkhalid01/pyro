import SwiftUI
import PyroCore

@MainActor @Observable
final class DuplicatesModel {
    let scan = Scan<[DuplicateGroup]>()
    var selected: Set<String> = []
    var outcome: RemovalOutcome?
    var checking = false
    var folder = NSHomeDirectory()

    func start() {
        outcome = nil; selected = []
        let folder = self.folder
        scan.run { report in DuplicateFinder.find(in: folder, progress: report) }
    }

    func chooseFolder() {
        let p = NSOpenPanel()
        p.canChooseDirectories = true; p.canChooseFiles = false; p.prompt = "Search here"
        if p.runModal() == .OK, let url = p.url { folder = url.path; start() }
    }

    /// Marks or unmarks a copy, always leaving at least one unmarked.
    func set(_ file: FoundFile, in group: DuplicateGroup, marked: Bool) {
        if !marked { selected.remove(file.path); return }
        guard group.files.filter({ !selected.contains($0.path) && $0.path != file.path }).count >= 1 else { NSSound.beep(); return }
        selected.insert(file.path)
    }

    func markExtras(_ groups: [DuplicateGroup]) { selected = Set(groups.flatMap { $0.files.dropFirst().map(\.path) }) }

    func trash(_ cleanup: Cleanup) async {
        guard let groups = scan.value else { return }
        let marked = selected
        checking = true
        // Files may have changed since the scan, so read them again before touching anything.
        let confirmed = await Task.detached(priority: .userInitiated) {
            groups.filter { g in g.files.contains { marked.contains($0.path) } }.flatMap { DuplicateFinder.confirm($0, removing: marked) }
        }.value
        checking = false
        let skipped = marked.count - confirmed.count
        guard !confirmed.isEmpty else {
            Dialog.inform("Nothing was removed", "The files have changed since the scan. Scan again to get a fresh list.")
            return
        }
        let note = skipped > 0 ? "\(skipped) changed since the scan and will be left alone." : "One copy of each file stays where it is."
        guard let o = await cleanup.trash(confirmed.map { .init(path: $0.path, bytes: $0.bytes, scope: .chosen) }, source: "Duplicates", what: "\(confirmed.count) duplicate\(confirmed.count == 1 ? "" : "s")", note: note) else { return }
        outcome = o
        let gone = Set(o.removed.map(\.original))
        selected.subtract(gone)
        scan.update(groups.compactMap { g in
            var g = g; g.files.removeAll { gone.contains($0.path) }
            return g.files.count > 1 ? g : nil
        })
    }
}

struct DuplicatesView: View {
    @Environment(AppModel.self) private var model
    private var dupes: DuplicatesModel { model.duplicates }

    var body: some View {
        FixedPage(title: "Duplicates", subtitle: "Files with exactly the same contents, whatever they are called.") {
            if case .done = dupes.scan.state {
                Button("Choose folder…") { dupes.chooseFolder() }
                Button("Scan again") { dupes.start() }
            }
        } content: {
            switch dupes.scan.state {
            case .idle:
                EmptyState(title: "Find identical files", message: "Pyro compares whole files over 1 MB, not just names. It leaves out the Library, hidden folders and the insides of apps.") {
                    HStack {
                        Button("Search home folder") { dupes.folder = NSHomeDirectory(); dupes.start() }.buttonStyle(.ember)
                        Button("Choose folder…") { dupes.chooseFolder() }
                    }
                    .padding(.top, 6)
                }
            case .running:
                ScanningState(title: "Comparing files", detail: Finder.pretty(dupes.scan.detail)) { dupes.scan.cancel() }
            case .failed(let m):
                EmptyState(art: "sleeping", title: "The scan stopped", message: m) { EmptyView() }
            case .done(let groups):
                if groups.isEmpty {
                    EmptyState(title: "No duplicates", message: "Every file over 1 MB in \(Finder.pretty(dupes.folder)) is one of a kind.") { EmptyView() }
                } else { results(groups) }
            }
        }
    }

    private func results(_ groups: [DuplicateGroup]) -> some View {
        VStack(spacing: 0) {
            List {
                if let o = dupes.outcome { OutcomeNote(outcome: o).listRowSeparator(.hidden) }
                ForEach(groups.prefix(500)) { g in
                    Section {
                        ForEach(g.files) { f in
                            HStack(spacing: 10) {
                                Toggle("Remove \(f.name)", isOn: Binding(get: { dupes.selected.contains(f.path) }, set: { dupes.set(f, in: g, marked: $0) })).labelsHidden()
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(f.name).lineLimit(1).truncationMode(.middle)
                                    Text(Finder.pretty((f.path as NSString).deletingLastPathComponent)).font(.system(size: 11)).foregroundStyle(Design.soft).lineLimit(1).truncationMode(.middle)
                                }
                                Spacer()
                                if !dupes.selected.contains(f.path) { Text("Keep").font(.system(size: 11)).foregroundStyle(Design.good) }
                                Text(f.modified.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(Design.soft).font(.system(size: 12))
                            }
                            .font(.system(size: 13))
                            .contextMenu { Button("Show in Finder") { Finder.reveal(f.path) } }
                        }
                    } header: {
                        Text("\(g.files.count) copies, \(g.bytes.bytes) each").monospacedDigit()
                    }
                }
                if groups.count > 500 { Text("Showing the 500 largest of \(groups.count) sets.").foregroundStyle(Design.soft) }
            }
            .listStyle(.inset).scrollContentBackground(.hidden).padding(.horizontal, Design.gutter - 16)
            let bytes = groups.reduce(Int64(0)) { sum, g in sum + g.bytes * Int64(g.files.filter { dupes.selected.contains($0.path) }.count) }
            ActionBar(text: dupes.selected.isEmpty ? "Up to \(groups.reduce(0) { $0 + $1.recoverable }.bytes) in extra copies" : "\(dupes.selected.count) marked, \(bytes.bytes)") {
                if dupes.checking { ProgressView().controlSize(.small) }
                Button(dupes.selected.isEmpty ? "Mark newer copies" : "Clear marks") { if dupes.selected.isEmpty { dupes.markExtras(Array(groups.prefix(500))) } else { dupes.selected = [] } }
                Button("Move to Trash…") { Task { await dupes.trash(model.cleanup) } }.buttonStyle(.ember).disabled(dupes.selected.isEmpty || dupes.checking || model.cleanup.working)
            }
        }
    }
}
