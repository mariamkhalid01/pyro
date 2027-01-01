import AppKit
import SwiftUI
import PyroCore

@MainActor @Observable
final class LauncherModel {
    private(set) var items: [LauncherItem]
    @ObservationIgnored private let store = JSONStore<[LauncherItem]>(name: "launcher")

    init() { items = store.load() ?? LauncherItem.defaults }

    func save(_ item: LauncherItem) {
        if let i = items.firstIndex(where: { $0.id == item.id }) { items[i] = item } else { items.append(item) }
        store.save(items)
    }
    func remove(_ item: LauncherItem) { items.removeAll { $0.id == item.id }; store.save(items) }
    func move(_ from: IndexSet, _ to: Int) { items.move(fromOffsets: from, toOffset: to); store.save(items) }
    func restoreDefaults() {
        let have = Set(items.map(\.target))
        items += LauncherItem.defaults.filter { !have.contains($0.target) }
        store.save(items)
    }

    func open(_ item: LauncherItem, query: String = "") {
        // A search with no words opens the site itself.
        if item.kind == .search, query.isEmpty, let host = item.url(query: "x").flatMap({ URL(string: "https://\($0.host ?? "")") }) { NSWorkspace.shared.open(host); return }
        guard let url = item.url(query: query) else { Dialog.inform("Could not open \(item.title)", item.problem ?? "The address is not valid."); return }
        if url.isFileURL, !FileManager.default.fileExists(atPath: url.path) { Dialog.inform("\(item.title) is missing", "Nothing exists at \(Finder.pretty(url.path)) any more."); return }
        NSWorkspace.shared.open(url)
    }
}

extension LauncherItem.Kind {
    var title: String { switch self { case .search: "Search"; case .website: "Website"; case .app: "App"; case .folder: "Folder" } }
    var symbol: String { switch self { case .search: "magnifyingglass"; case .website: "globe"; case .app: "app"; case .folder: "folder" } }
}

struct LauncherView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""
    @State private var editing: LauncherItem?
    @FocusState private var searching: Bool

    var body: some View {
        let launcher = model.launcher
        let searches = launcher.items.filter { $0.kind == .search }
        FixedPage(title: "Launcher", subtitle: "Search your sources together, and open your sites, apps and folders by keyword.") {
            Menu("Add") {
                ForEach(LauncherItem.Kind.allCases, id: \.self) { k in
                    Button(k.title, systemImage: k.symbol) { editing = LauncherItem(title: "", kind: k, target: k == .search ? "https://example.com/search?q={query}" : "") }
                }
                Divider()
                Button("Restore built-in searches") { launcher.restoreDefaults() }
            }
            .fixedSize()
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Research a topic", text: $query).textFieldStyle(.roundedBorder).controlSize(.large).focused($searching)
                        .onSubmit { if let first = searches.first, !query.isEmpty { launcher.open(first, query: query) } }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack { ForEach(searches) { s in Button(s.title) { launcher.open(s, query: query) }.disabled(query.trimmingCharacters(in: .whitespaces).isEmpty) } }
                    }
                }
                .padding(.horizontal, Design.gutter)
                List {
                    ForEach(launcher.items) { i in
                        HStack(spacing: 12) {
                            icon(i).frame(width: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(i.title)
                                Text(i.target).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                            }
                            Spacer()
                            if !i.keyword.isEmpty { Text(i.keyword).font(.system(size: 12, design: .monospaced)).padding(.horizontal, 7).padding(.vertical, 2).background(Design.fill, in: RoundedRectangle(cornerRadius: 5)) }
                            Button("Open") { launcher.open(i) }.controlSize(.small)
                            Button("Edit") { editing = i }.controlSize(.small)
                        }
                        .font(.system(size: 13)).padding(.vertical, 4)
                        .contextMenu { Button("Edit…") { editing = i }; Button("Delete", role: .destructive) { launcher.remove(i) } }
                    }
                    .onMove { launcher.move($0, $1) }
                }
                .listStyle(.inset).scrollContentBackground(.hidden).padding(.horizontal, Design.gutter - 16)
                Text("Press \(model.hotKeys.combos["palette"]?.text ?? "the command bar shortcut") anywhere, then type a keyword and your topic, such as “gs sleep and memory”.")
                    .font(.system(size: 12)).foregroundStyle(.secondary).padding(.horizontal, Design.gutter).padding(.bottom, 16)
            }
        }
        .sheet(item: $editing) { LauncherEditor(item: $0).environment(model) }
    }

    @ViewBuilder private func icon(_ i: LauncherItem) -> some View {
        if i.kind == .app || i.kind == .folder, let u = i.url() { Image(nsImage: NSWorkspace.shared.icon(forFile: u.path)).resizable().frame(width: 20, height: 20) }
        else { Image(systemName: i.kind.symbol).foregroundStyle(.secondary) }
    }
}

private struct LauncherEditor: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var item: LauncherItem

    private var exists: Bool { model.launcher.items.contains { $0.id == item.id } }
    private var problem: String? {
        if let p = item.problem { return p }
        let clash = model.launcher.items.first { $0.id != item.id && !item.keyword.isEmpty && $0.keyword.caseInsensitiveCompare(item.keyword) == .orderedSame }
        return clash.map { "\($0.title) already uses that keyword." }
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                TextField("Name", text: $item.title)
                TextField("Keyword", text: $item.keyword, prompt: Text("Optional"))
                switch item.kind {
                case .search: TextField("Address", text: $item.target, axis: .vertical)
                case .website: TextField("Address", text: $item.target, prompt: Text("https://"))
                case .app, .folder:
                    LabeledContent(item.kind.title) {
                        HStack {
                            Text(item.target.isEmpty ? "None chosen" : Finder.pretty(item.target)).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                            Button("Choose…", action: choose)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            HStack {
                if exists { Button("Delete", role: .destructive) { model.launcher.remove(item); dismiss() } }
                Text(item.title.isEmpty ? "" : problem ?? "").font(.system(size: 12)).foregroundStyle(.secondary)
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { model.launcher.save(item); dismiss() }.buttonStyle(.ember).keyboardShortcut(.defaultAction).disabled(problem != nil)
            }
            .padding(16)
        }
        .frame(width: 460, height: 280).tint(Design.ember)
    }

    private func choose() {
        let p = NSOpenPanel()
        p.canChooseDirectories = item.kind == .folder; p.canChooseFiles = item.kind == .app
        if item.kind == .app { p.allowedContentTypes = [.application]; p.directoryURL = URL(fileURLWithPath: "/Applications") }
        guard p.runModal() == .OK, let url = p.url else { return }
        item.target = url.path
        if item.title.isEmpty { item.title = url.deletingPathExtension().lastPathComponent }
    }
}
