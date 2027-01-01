import SwiftUI
import PyroCore

struct TextToolsView: View {
    @Environment(AppModel.self) private var model
    @State private var tool = TextTool.formatJSON
    @State private var input = ""

    var body: some View {
        let result = Result { input.isEmpty ? "" : try tool.run(input) }
        FixedPage(title: "Text tools", subtitle: "Format, encode, hash and tidy text without pasting it into a website.") {
            Button("New UUID") { let id = UUID().uuidString; model.clipboard.copy(id); model.tell("UUID copied.") }.help("Copies a new random identifier")
            Picker("Tool", selection: $tool) {
                ForEach(TextTool.groups, id: \.0) { g in Section(g.0) { ForEach(g.1) { Text($0.rawValue).tag($0) } } }
            }
            .labelsHidden().fixedSize()
        } content: {
            VStack(spacing: 14) {
                pane("Your text", "\(input.count.counted("character")) · \((input.isEmpty ? 0 : input.split(whereSeparator: \.isWhitespace).count).counted("word"))") {
                    TextEditor(text: $input)
                } actions: {
                    Button("Paste") { input = NSPasteboard.general.string(forType: .string) ?? input }
                    Button("Clear") { input = "" }.disabled(input.isEmpty)
                }
                switch result {
                case .success(let out):
                    pane("Result", "") {
                        ScrollView { Text(out).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .topLeading).padding(.horizontal, 5) }
                    } actions: {
                        Button("Use as input") { input = out }.disabled(out.isEmpty)
                        Button("Copy") { model.clipboard.copy(out) }.disabled(out.isEmpty)
                    }
                case .failure(let e):
                    pane("Result", "") { Label(e.localizedDescription, systemImage: "exclamationmark.triangle").foregroundStyle(Design.soft).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) } actions: { EmptyView() }
                }
            }
            .padding(.horizontal, Design.gutter).padding(.bottom, 28)
        }
    }

    private func pane(_ title: String, _ note: String, @ViewBuilder content: () -> some View, @ViewBuilder actions: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Design.text)
                Text(note).font(.system(size: 11)).foregroundStyle(Design.soft)
                Spacer()
                actions()
            }
            .controlSize(.small).frame(height: 22)
            content().font(.system(size: 13, design: .monospaced)).scrollContentBackground(.hidden)
                .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
                .overlay(RoundedRectangle(cornerRadius: Design.radius).strokeBorder(Design.hairline))
        }
    }
}
