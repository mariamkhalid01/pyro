import SwiftUI
import PyroCore

struct CleanupHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        FixedPage(title: "Cleanup history", subtitle: "Everything Pyro has removed, and a way back while it is still in the Trash.") {
            if !model.cleanup.history.isEmpty {
                Button("Clear history…") {
                    if Dialog.confirm("Clear the cleanup history?", "Files in the Trash stay there, but Pyro will no longer be able to put them back for you.", action: "Clear history", destructive: true) { model.cleanup.clearHistory() }
                }
            }
        } content: {
            if model.cleanup.history.isEmpty {
                EmptyState(art: "sleeping", title: "Nothing removed yet", message: "When you clean something up, it is listed here so you can put it back.") { EmptyView() }
            } else {
                List(model.cleanup.history) { record in
                    DisclosureGroup {
                        ForEach(record.items.prefix(200), id: \.self) { item in
                            HStack {
                                Text(Finder.pretty(item.original)).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                                Spacer()
                                Text(item.bytes.bytes).foregroundStyle(Design.soft).monospacedDigit()
                            }
                            .font(.system(size: 12))
                        }
                        if record.items.count > 200 { Text("and \(record.items.count - 200) more").font(.system(size: 12)).foregroundStyle(Design.soft) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.source).font(.system(size: 13, weight: .medium))
                                Text("\(record.date.formatted(date: .abbreviated, time: .shortened)) · \(record.items.count) item\(record.items.count == 1 ? "" : "s") · \(record.bytes.bytes)")
                                    .font(.system(size: 11)).foregroundStyle(Design.soft)
                            }
                            Spacer()
                            if record.permanent {
                                Text("Deleted permanently").font(.system(size: 11)).foregroundStyle(Design.soft)
                            } else {
                                Button("Put back") { restore(record) }.controlSize(.small)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
                .listStyle(.inset).scrollContentBackground(.hidden)
                .padding(.horizontal, Design.gutter - 16)
            }
        }
    }

    private func restore(_ record: CleanupRecord) {
        let failures = model.cleanup.restore(record)
        guard let first = failures.first else { return }
        Dialog.inform("\(failures.count) item\(failures.count == 1 ? "" : "s") could not be put back",
                      "\(Finder.pretty(first.path)): \(first.reason)\n\nYou can also open the Trash, right-click the item and choose Put Back.")
    }
}
