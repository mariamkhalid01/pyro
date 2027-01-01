import AppKit
import SwiftUI
import PyroCore

@MainActor @Observable
final class StorageModel {
    let scan = Scan<StorageReport>()
    var trail: [StorageNode] = []
    var space = VolumeSpace.startup()
    var outcome: RemovalOutcome?
    /// Bumped after a removal, because the tree itself is not observable.
    var revision = 0

    init() { scan.onDone = { [unowned self] in trail = [$0.root]; space = VolumeSpace.startup() } }

    func start(_ path: String) {
        outcome = nil
        scan.run { report in StorageScanner.scan(path, progress: report) }
    }

    func chooseFolder() {
        let p = NSOpenPanel()
        p.canChooseDirectories = true; p.canChooseFiles = false
        p.prompt = "Measure"
        if p.runModal() == .OK, let url = p.url { start(url.path) }
    }

    func remove(_ node: StorageNode, _ cleanup: Cleanup) async {
        guard let o = await cleanup.trash([.init(path: node.path, bytes: node.bytes, scope: .chosen)], source: "Storage map", what: "“\(node.name)”") else { return }
        outcome = o
        if !o.removed.isEmpty, let root = trail.first { root.remove(node.path); revision += 1 }
    }
}

struct StorageView: View {
    @Environment(AppModel.self) private var model
    private var storage: StorageModel { model.storage }

    var body: some View {
        FixedPage(title: "Storage map", subtitle: "See which folders take up the most space, and step inside them.") {
            if case .done = storage.scan.state { scopeMenu("Measure again") }
        } content: {
            VStack(spacing: 0) {
                if let space = storage.space { SpaceBar(space: space).padding(.horizontal, Design.gutter).padding(.bottom, 18) }
                switch storage.scan.state {
                case .idle:
                    EmptyState(title: "Where did the space go?", message: "Measuring your home folder usually takes under a minute. macOS may ask before Pyro looks in some folders.") {
                        HStack {
                            Button("Measure home folder") { storage.start(NSHomeDirectory()) }.buttonStyle(.ember)
                            scopeMenu("Somewhere else")
                        }
                        .padding(.top, 6)
                    }
                case .running:
                    ScanningState(title: "Measuring folders", detail: Finder.pretty(storage.scan.detail)) { storage.scan.cancel() }
                case .failed(let m):
                    EmptyState(art: "sleeping", title: "Could not measure", message: m) { EmptyView() }
                case .done(let report):
                    if let here = storage.trail.last { browser(here, report).id(storage.revision) }
                }
            }
        }
    }

    private func scopeMenu(_ title: String) -> some View {
        Menu(title) {
            Button("Home folder") { storage.start(NSHomeDirectory()) }
            Button("Applications") { storage.start("/Applications") }
            Button("Whole disk") { storage.start("/System/Volumes/Data") }
            Divider()
            Button("Choose a folder…") { storage.chooseFolder() }
        }
        .fixedSize()
    }

    private func browser(_ here: StorageNode, _ report: StorageReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 4) {
                ForEach(Array(storage.trail.enumerated()), id: \.element.id) { i, node in
                    if i > 0 { Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(.tertiary) }
                    Button(i == 0 ? Finder.pretty(node.path) : node.name) { storage.trail = Array(storage.trail.prefix(i + 1)) }
                        .buttonStyle(.plain).foregroundStyle(i == storage.trail.count - 1 ? .primary : .secondary).lineLimit(1)
                }
                Spacer()
                Text("\(here.bytes.bytes) in \(here.files.counted("file"))").foregroundStyle(.secondary).monospacedDigit()
            }
            .font(.system(size: 12, weight: .medium))
            if let o = storage.outcome, !o.failed.isEmpty { OutcomeNote(outcome: o) }
            TreemapView(node: here, open: open).frame(height: 210)
            list(here)
            if !report.blocked.isEmpty {
                Text("macOS kept \(report.blocked.count.formatted()) folder\(report.blocked.count == 1 ? "" : "s") private, so the true total is higher.")
                    .font(.system(size: 11)).foregroundStyle(.secondary).padding(.bottom, 12)
            }
        }
        .padding(.horizontal, Design.gutter)
    }

    private func open(_ node: StorageNode) { if node.canOpen { storage.trail.append(node) } }

    private func list(_ here: StorageNode) -> some View {
        List {
            ForEach(here.children.prefix(300)) { node in
                HStack(spacing: 10) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: node.path)).resizable().frame(width: 18, height: 18)
                    Text(node.name).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    ShareBar(fraction: Double(node.bytes) / Double(max(1, here.bytes))).frame(width: 110)
                    Text(node.bytes.bytes).monospacedDigit().frame(width: 78, alignment: .trailing)
                    Image(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(.tertiary).opacity(node.canOpen ? 1 : 0)
                }
                .font(.system(size: 13))
                .contentShape(Rectangle())
                .onTapGesture { open(node) }
                .accessibilityAddTraits(node.canOpen ? .isButton : [])
                .contextMenu {
                    if node.canOpen { Button("Open here") { open(node) } }
                    Button("Show in Finder") { Finder.reveal(node.path) }
                    Divider()
                    Button("Move to Trash…") { Task { await storage.remove(node, model.cleanup) } }
                }
            }
            if here.smallBytes > 0 {
                HStack { Text("Smaller items").foregroundStyle(.secondary); Spacer(); Text(here.smallBytes.bytes).foregroundStyle(.secondary).monospacedDigit().padding(.trailing, 20) }
                    .font(.system(size: 13))
            }
        }
        .listStyle(.plain).scrollContentBackground(.hidden)
    }
}

/// How full the startup disk is.
struct SpaceBar: View {
    let space: VolumeSpace
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(space.available.bytes) available").font(.system(size: 13, weight: .medium))
                Spacer()
                Text("\(space.used.bytes) used of \(space.total.bytes)").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .monospacedDigit()
            ShareBar(fraction: space.usedFraction, height: 8)
        }
        .accessibilityElement(children: .combine)
    }
}

struct ShareBar: View {
    let fraction: Double
    var height: CGFloat = 5
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.1))
                Capsule().fill(Design.seriesA).frame(width: max(fraction > 0 ? height : 0, g.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Folder sizes as areas. One hue; the biggest tiles are the strongest.
struct TreemapView: View {
    let node: StorageNode
    let open: (StorageNode) -> Void
    @State private var hovered: String?

    var body: some View {
        let shown = Array(node.children.prefix(28))
        GeometryReader { g in
            let rects = Treemap.layout(shown.map { Double($0.bytes) }, in: CGRect(origin: .zero, size: g.size))
            let biggest = Double(shown.first?.bytes ?? 1)
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, child in
                let r = rects[i].insetBy(dx: 1, dy: 1)
                if r.width > 2, r.height > 2 {
                    let strength = 0.16 + 0.5 * (Double(child.bytes) / max(1, biggest)).squareRoot()
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Design.seriesA.opacity(hovered == child.id ? min(1, strength + 0.15) : strength))
                        .overlay(alignment: .topLeading) {
                            if r.width > 64, r.height > 34 {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(child.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                                    Text(child.bytes.bytes).font(.system(size: 11)).opacity(0.8).lineLimit(1)
                                }
                                .padding(7)
                            }
                        }
                        .frame(width: r.width, height: r.height)
                        .position(x: r.midX, y: r.midY)
                        .help("\(child.name), \(child.bytes.bytes)")
                        .onHover { hovered = $0 ? child.id : (hovered == child.id ? nil : hovered) }
                        .onTapGesture { open(child) }
                }
            }
        }
        // The list underneath says the same thing in words.
        .accessibilityHidden(true)
    }
}
