import SwiftUI
import PyroCore

@MainActor @Observable
final class SnippetsModel {
    private(set) var items: [Snippet]
    @ObservationIgnored private let store = JSONStore<[Snippet]>(name: "snippets")
    init() { items = store.load() ?? [] }
    func save(_ s: Snippet) { if let i = items.firstIndex(where: { $0.id == s.id }) { items[i] = s } else { items.append(s) }; store.save(items) }
    func remove(_ s: Snippet) { items.removeAll { $0.id == s.id }; store.save(items) }
    func text(_ s: Snippet) -> String { s.filled(clipboard: s.text.contains("{clipboard}") ? NSPasteboard.general.string(forType: .string) ?? "" : "") }
}

struct SnippetsView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: Snippet?

    var body: some View {
        let items = model.snippets.items
        Group {
            if items.isEmpty {
                FixedPage(title: "Snippets", subtitle: "Text you type often, ready in any app.") { EmptyView() } content: {
                    EmptyState(art: "reading", title: "Stop typing it again", message: "Save an address, a reply or a template. Then open the command bar anywhere, type its name and press Return to paste it.") {
                        Button("New snippet") { editing = Snippet() }.buttonStyle(.ember).padding(.top, 6)
                    }
                }
            } else {
                Page(title: "Snippets", subtitle: "Open the command bar in any app, type a snippet's name and press Return.") {
                    Button("New snippet") { editing = Snippet() }.buttonStyle(.ember)
                } content: {
                    RowGroup(footnote: model.permissions.accessibility ? nil : "Without Accessibility access Pyro copies the snippet, and you paste it yourself.") {
                        ForEach(items) { s in
                            Row(symbol: "text.quote", title: s.title, detail: String(s.text.prefix(120)).replacingOccurrences(of: "\n", with: " "), last: s.id == items.last?.id) {
                                Button("Copy") { model.clipboard.copy(model.snippets.text(s)) }.controlSize(.small)
                                Button("Edit") { editing = s }.controlSize(.small)
                            }
                        }
                    }
                }
            }
        }
        .sheet(item: $editing) { Editor(snippet: $0, exists: model.snippets.items.contains($0)).environment(model) }
    }

    private struct Editor: View {
        @Environment(AppModel.self) private var model
        @Environment(\.dismiss) private var dismiss
        @State var snippet: Snippet
        let exists: Bool
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Name", text: $snippet.title).textFieldStyle(.roundedBorder)
                TextEditor(text: $snippet.text).font(.system(size: 13)).scrollContentBackground(.hidden).padding(8)
                    .background(Design.fill, in: RoundedRectangle(cornerRadius: 8)).accessibilityLabel("Snippet text")
                HStack {
                    Text("Insert").foregroundStyle(.secondary)
                    ForEach(["{date}", "{time}", "{clipboard}"], id: \.self) { t in Button(t) { snippet.text += t } }
                }
                .font(.system(size: 12)).controlSize(.small)
                HStack {
                    if exists { Button("Delete", role: .destructive) { model.snippets.remove(snippet); dismiss() } }
                    Spacer()
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                    Button("Save") { model.snippets.save(snippet); dismiss() }.buttonStyle(.ember)
                        .disabled(snippet.title.trimmingCharacters(in: .whitespaces).isEmpty || snippet.text.isEmpty)
                }
            }
            .padding(20).frame(width: 460, height: 340).tint(Design.ember)
        }
    }
}
