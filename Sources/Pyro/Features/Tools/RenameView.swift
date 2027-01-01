import SwiftUI
import PyroCore

/// Opens a file chooser and returns what was picked.
@MainActor func chooseFiles(images: Bool = false) -> [String] {
    let p = NSOpenPanel()
    p.allowsMultipleSelection = true; p.canChooseDirectories = false
    if images { p.allowedContentTypes = [.image] }
    return p.runModal() == .OK ? p.urls.map(\.path) : []
}

@MainActor @Observable
final class RenameModel {
    private(set) var paths: [String] = []
    var rule = RenameRule() { didSet { refresh() } }
    private(set) var plan = RenamePlan(entries: [])
    private(set) var done: [(from: String, to: String)] = []

    func add(_ new: [String]) {
        paths += new.filter { !paths.contains($0) }
        paths.sort { $0.localizedStandardCompare($1) == .orderedAscending }
        done = []; refresh()
    }
    func clear() { paths = []; done = []; refresh() }
    func refresh() { plan = Renamer.plan(paths, rule) }

    func apply() {
        // Look at the disk again: files may have changed since the preview.
        refresh()
        guard plan.ready else { return }
        do {
            let result = try Renamer.apply(plan)
            paths = plan.entries.map(\.newPath); rule = RenameRule(); done = result
        } catch { Dialog.inform("Nothing was renamed", "Every file still has its old name. \(error.localizedDescription)"); refresh() }
    }

    func undo() {
        do {
            try Renamer.undo(done)
            let back = Dictionary(uniqueKeysWithValues: done.map { ($0.to, $0.from) })
            paths = paths.map { back[$0] ?? $0 }; done = []; refresh()
        } catch { Dialog.inform("Could not undo", error.localizedDescription) }
    }
}

struct RenameView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var m = model.rename
        FixedPage(title: "Rename files", subtitle: "Change many names at once. You see every new name before anything happens.") {
            if !m.paths.isEmpty {
                Button("Clear") { m.clear() }
                Button("Add files…") { m.add(chooseFiles()) }
                if !m.done.isEmpty { Button("Undo") { m.undo() } }
                Button(m.plan.changeCount == 0 ? "Rename" : "Rename \(m.plan.changeCount)") { m.apply() }.buttonStyle(.ember).disabled(!m.plan.ready)
            }
        } content: {
            if m.paths.isEmpty {
                EmptyState(title: "Drop files here", message: "Find and replace, add numbers, or tidy capitals. File extensions are never changed.") {
                    Button("Choose files…") { m.add(chooseFiles()) }.buttonStyle(.ember).padding(.top, 6)
                }
            } else {
                VStack(spacing: 12) {
                    Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 10) {
                        GridRow {
                            TextField("Find", text: $m.rule.find); TextField("Replace with", text: $m.rule.replace)
                            Toggle("Use patterns", isOn: $m.rule.usesPattern).help("Treats Find as a regular expression. $1 inserts the first group.")
                        }
                        GridRow {
                            TextField("Add before", text: $m.rule.prefix); TextField("Add after", text: $m.rule.suffix)
                            Picker("Capitals", selection: $m.rule.letterCase) { ForEach(RenameRule.Case.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.fixedSize()
                        }
                        GridRow {
                            Toggle("Add numbers", isOn: $m.rule.numbered)
                            Stepper("Starting at \(m.rule.firstNumber)", value: $m.rule.firstNumber, in: 0...99_999).disabled(!m.rule.numbered)
                        }
                    }
                    .textFieldStyle(.roundedBorder).font(.system(size: 13)).padding(.horizontal, Design.gutter)
                    if let p = m.plan.problem { Label(p, systemImage: "exclamationmark.triangle").foregroundStyle(Design.gold) }
                    List(m.plan.entries) { e in
                        HStack(spacing: 12) {
                            Text(e.oldName).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle).frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "arrow.right").foregroundStyle(.tertiary).accessibilityLabel("becomes")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.newName).fontWeight(e.changes ? .medium : .regular).foregroundStyle(e.changes ? .primary : .secondary).lineLimit(1).truncationMode(.middle)
                                if let p = e.problem { Label(p, systemImage: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundStyle(Design.gold) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .font(.system(size: 13)).padding(.vertical, 3)
                    }
                    .listStyle(.inset).scrollContentBackground(.hidden).padding(.horizontal, Design.gutter - 16)
                }
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter { $0.isFileURL && !$0.hasDirectoryPath }.map(\.path)
            m.add(files); return !files.isEmpty
        }
    }
}
