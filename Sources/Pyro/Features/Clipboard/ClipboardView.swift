import SwiftUI
import PyroCore

struct ClipboardView: View {
    @Environment(AppModel.self) private var model
    @State private var search = ""

    var body: some View {
        @Bindable var board = model.clipboard
        FixedPage(title: "Clipboard", subtitle: "Text you copied recently. It never leaves this Mac.") {
            if board.enabled {
                TextField("Search", text: $search).textFieldStyle(.roundedBorder).frame(width: 180)
                Menu {
                    Toggle("Keep after Pyro quits", isOn: $board.remembers)
                    Button("Clear unpinned", role: .destructive) { board.clear() }
                    Divider()
                    Button("Turn off clipboard history") { board.enabled = false }
                } label: { Image(systemName: "ellipsis.circle") }.menuIndicator(.hidden).fixedSize().accessibilityLabel("Clipboard options")
            }
        } content: {
            if !board.enabled {
                EmptyState(art: "reading", title: "Copy more than one thing at a time", message: "When this is on, Pyro remembers the last 100 pieces of text you copy. It skips anything password managers mark as private, and forgets everything when it quits unless you say otherwise.") {
                    Button("Turn on clipboard history") { board.enabled = true }.buttonStyle(.ember).padding(.top, 6)
                }
            } else {
                let entries = board.history.search(search)
                if entries.isEmpty {
                    EmptyState(art: "reading", title: search.isEmpty ? "Ready and waiting" : "No matches", message: search.isEmpty ? "Copy some text and it will show up here." : "Nothing you copied contains “\(search)”.") { EmptyView() }
                } else {
                    List(entries) { e in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(e.text.trimmingCharacters(in: .whitespacesAndNewlines)).lineLimit(3).font(.system(size: 13))
                                Text([e.source, e.date.formatted(.relative(presentation: .named))].compactMap { $0 }.joined(separator: " · ")).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { board.togglePin(e.id) } label: { Image(systemName: e.pinned ? "pin.fill" : "pin") }.buttonStyle(.borderless).foregroundStyle(e.pinned ? Design.ember : .secondary).help(e.pinned ? "Unpin" : "Pin").accessibilityLabel(e.pinned ? "Unpin" : "Pin")
                            Button("Copy") { board.copy(e.text) }.controlSize(.small)
                        }
                        .padding(.vertical, 5)
                        .contextMenu { Button("Copy") { board.copy(e.text) }; Button("Delete", role: .destructive) { board.remove(e.id) } }
                    }
                    .listStyle(.inset).scrollContentBackground(.hidden).padding(.horizontal, Design.gutter - 16)
                }
                Text("Press \(model.hotKeys.combos["clipboard"]?.text ?? "the clipboard shortcut") in any app to search this list.").font(.system(size: 12)).foregroundStyle(.secondary).padding(.vertical, 12)
            }
        }
    }
}
