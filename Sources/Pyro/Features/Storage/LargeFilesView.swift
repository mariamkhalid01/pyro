import SwiftUI
import PyroCore

@MainActor @Observable
final class LargeFilesModel {
    let scan = Scan<[FoundFile]>()
    var filter = FileFilter()
    var selected: Set<String> = []
    var outcome: RemovalOutcome?

    func start() {
        outcome = nil; selected = []
        scan.run { report in LargeFileFinder.find(in: NSHomeDirectory(), minimum: 50_000_000, progress: report) }
    }

    func shown(_ files: [FoundFile]) -> [FoundFile] { let now = Date(); return files.filter { filter.matches($0, now: now) } }

    func trash(_ files: [FoundFile], _ cleanup: Cleanup) async {
        guard let o = await cleanup.trash(files.map { .init(path: $0.path, bytes: $0.bytes, scope: .chosen) }, source: "Large files", what: files.count.counted("file")) else { return }
        outcome = o
        let gone = Set(o.removed.map(\.original))
        selected.subtract(gone)
        if let all = scan.value { scan.update(all.filter { !gone.contains($0.path) }) }
    }
}

struct LargeFilesView: View {
    @Environment(AppModel.self) private var model
    @State private var order = [KeyPathComparator(\FoundFile.bytes, order: .reverse)]

    var body: some View {
        @Bindable var large = model.largeFiles
        FixedPage(title: "Large files", subtitle: "Big files in your home folder that you may have forgotten about.") {
            if case .done = large.scan.state { Button("Scan again") { large.start() } }
        } content: {
            switch large.scan.state {
            case .idle:
                EmptyState(title: "Find the heavy stuff", message: "Pyro lists files over 50 MB in your home folder. It leaves out the Library, hidden folders and the insides of apps.") {
                    Button("Find large files") { large.start() }.buttonStyle(.ember).padding(.top, 6)
                }
            case .running:
                ScanningState(title: "Looking for large files", detail: Finder.pretty(large.scan.detail)) { large.scan.cancel() }
            case .failed(let m):
                EmptyState(art: "sleeping", title: "The scan stopped", message: m) { EmptyView() }
            case .done(let all):
                let files = large.shown(all).sorted(using: order)
                VStack(spacing: 0) {
                    HStack(spacing: 16) {
                        Picker("Size", selection: $large.filter.minimumBytes) {
                            Text("Over 50 MB").tag(Int64(50_000_000)); Text("Over 100 MB").tag(Int64(100_000_000))
                            Text("Over 500 MB").tag(Int64(500_000_000)); Text("Over 1 GB").tag(Int64(1_000_000_000))
                        }
                        Picker("Type", selection: $large.filter.category) {
                            Text("Any").tag(FileCategory?.none)
                            ForEach(FileCategory.allCases) { Text($0.title).tag(FileCategory?.some($0)) }
                        }
                        Picker("Last changed", selection: $large.filter.untouchedDays) {
                            Text("Any time").tag(0); Text("Over a month ago").tag(30); Text("Over 6 months ago").tag(182); Text("Over a year ago").tag(365)
                        }
                        Spacer()
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Design.gutter).padding(.bottom, 12)
                    if let o = large.outcome { OutcomeNote(outcome: o).padding(.horizontal, Design.gutter).padding(.bottom, 12) }
                    if files.isEmpty {
                        EmptyState(title: "No matches", message: all.isEmpty ? "There are no files over 50 MB here." : "Nothing fits these filters.") { EmptyView() }
                    } else {
                        Table(files, selection: $large.selected, sortOrder: $order) {
                            TableColumn("Name", value: \.name) { f in
                                HStack(spacing: 8) {
                                    Image(systemName: f.category.symbol).foregroundStyle(Design.soft).frame(width: 18)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(f.name).lineLimit(1).truncationMode(.middle)
                                        Text(Finder.pretty((f.path as NSString).deletingLastPathComponent)).font(.system(size: 11)).foregroundStyle(Design.soft).lineLimit(1).truncationMode(.middle)
                                    }
                                }
                                .padding(.vertical, 3)
                            }
                            TableColumn("Last changed", value: \.modified) { Text($0.modified.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(Design.soft) }.width(110)
                            TableColumn("Size", value: \.bytes) { Text($0.bytes.bytes).monospacedDigit() }.width(90)
                        }
                        .tableStyle(.inset(alternatesRowBackgrounds: false))
                        .scrollContentBackground(.hidden)
                        .contextMenu(forSelectionType: String.self) { ids in
                            if let first = ids.first { Button("Show in Finder") { Finder.reveal(first) } }
                        } primaryAction: { ids in if let first = ids.first { Finder.reveal(first) } }
                        .padding(.horizontal, Design.gutter - 12)
                    }
                    let chosen = files.filter { large.selected.contains($0.id) }
                    ActionBar(text: chosen.isEmpty ? "\(files.count.counted("file")), \(files.reduce(0) { $0 + $1.bytes }.bytes)" : "\(chosen.count) selected, \(chosen.reduce(0) { $0 + $1.bytes }.bytes)") {
                        Button("Show in Finder") { if let f = chosen.first { Finder.reveal(f.path) } }.disabled(chosen.isEmpty)
                        Button("Move to Trash…") { Task { await large.trash(chosen, model.cleanup) } }.buttonStyle(.ember).disabled(chosen.isEmpty || model.cleanup.working)
                    }
                }
            }
        }
    }
}
