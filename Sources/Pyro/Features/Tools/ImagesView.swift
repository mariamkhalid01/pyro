import SwiftUI
import PyroCore

@MainActor @Observable
final class ImagesModel {
    struct Item: Identifiable { var id: String { path }; let path: String; var bytes: Int64; var result: ImageConverter.Result?; var problem: String? }
    private(set) var items: [Item] = []
    var format = ImageFormat.jpeg
    var quality = 0.75
    var maxSide = 0
    private(set) var running = false
    @ObservationIgnored private var task: Task<Void, Never>?

    func add(_ paths: [String]) {
        for p in paths where !items.contains(where: { $0.path == p }) {
            items.append(Item(path: p, bytes: (try? FileManager.default.attributesOfItem(atPath: p)[.size] as? Int64) ?? 0))
        }
    }
    func clear() { items = [] }
    func stop() { task?.cancel() }

    func start() {
        guard !running else { return }
        running = true
        let (format, quality, side) = (format, quality, maxSide == 0 ? nil : maxSide)
        for i in items.indices { items[i].result = nil; items[i].problem = nil }
        task = Task {
            // One at a time: a large photo needs hundreds of megabytes while it is open.
            for path in items.map(\.path) {
                if Task.isCancelled { break }
                let r = await Task.detached(priority: .userInitiated) { Result { try autoreleasepool { try ImageConverter.convert(path, to: format, quality: quality, maxSide: side) } } }.value
                guard let i = items.firstIndex(where: { $0.path == path }) else { continue }
                switch r { case .success(let v): items[i].result = v; case .failure(let e): items[i].problem = e.localizedDescription }
            }
            running = false
        }
    }
}

struct ImagesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var m = model.images
        let done = m.items.compactMap(\.result)
        FixedPage(title: "Images", subtitle: "Make smaller or converted copies. Your originals stay as they are.") {
            if !m.items.isEmpty {
                Button("Clear") { m.clear() }.disabled(m.running)
                Button("Add images…") { m.add(chooseFiles(images: true)) }.disabled(m.running)
                if m.running { Button("Stop") { m.stop() } } else { Button("Make copies") { m.start() }.buttonStyle(.ember) }
            }
        } content: {
            if m.items.isEmpty {
                EmptyState(title: "Drop images here", message: "Shrink photos for email, convert them, and remove the location and camera details hidden inside.") {
                    Button("Choose images…") { m.add(chooseFiles(images: true)) }.buttonStyle(.ember).padding(.top, 6)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 20) {
                        Picker("Format", selection: $m.format) { ForEach(ImageFormat.allCases) { Text($0.rawValue).tag($0) } }.fixedSize()
                        Picker("Longest side", selection: $m.maxSide) { Text("Original").tag(0); ForEach([4096, 2048, 1280, 800], id: \.self) { Text("\($0.formatted(.number.grouping(.never))) px").tag($0) } }.fixedSize()
                        if m.format.lossy { Slider(value: $m.quality, in: 0.3...1) { Text("Quality") }.frame(maxWidth: 220); Text(m.quality, format: .percent.precision(.fractionLength(0))).monospacedDigit().foregroundStyle(Design.soft) }
                    }
                    .disabled(m.running).padding(.horizontal, Design.gutter)
                    List(m.items) { i in
                        HStack(spacing: 12) {
                            Image(systemName: i.problem != nil ? "exclamationmark.triangle.fill" : i.result != nil ? "checkmark.circle.fill" : "photo").foregroundStyle(i.problem != nil ? Design.warning : i.result != nil ? Design.good : Design.soft).frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text((i.path as NSString).lastPathComponent).lineLimit(1).truncationMode(.middle)
                                if let p = i.problem { Text(p).font(.system(size: 11)).foregroundStyle(Design.soft) }
                            }
                            Spacer()
                            if let r = i.result {
                                Text("\(r.before.bytes) → \(r.after.bytes)").monospacedDigit().foregroundStyle(Design.soft)
                                Button("Show") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: r.path)]) }.controlSize(.small)
                            } else { Text(i.bytes.bytes).monospacedDigit().foregroundStyle(Design.soft) }
                        }
                        .font(.system(size: 13)).padding(.vertical, 4)
                    }
                    .listStyle(.inset).scrollContentBackground(.hidden).padding(.horizontal, Design.gutter - 16)
                    if !done.isEmpty, !m.running {
                        let a = done.reduce(0) { $0 + $1.before }, b = done.reduce(0) { $0 + $1.after }
                        Text("\(done.count.counted("copy", "copies")) made, saved beside the originals. " + (b < a ? "Together they are \((a - b).bytes) smaller." : "They are larger than the originals. Try a lower quality or a smaller size."))
                            .font(.system(size: 12)).foregroundStyle(Design.soft).padding(.horizontal, Design.gutter).padding(.bottom, 16)
                    }
                }
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !m.running else { return false }
            let files = urls.filter { $0.isFileURL && !$0.hasDirectoryPath }.map(\.path)
            m.add(files); return !files.isEmpty
        }
    }
}
