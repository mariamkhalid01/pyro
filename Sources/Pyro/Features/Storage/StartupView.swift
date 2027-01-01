import SwiftUI
import PyroCore

@MainActor @Observable
final class StartupModel {
    let scan = Scan<[StartupItem]>()
    private(set) var busy: String?

    func load() { scan.run { _ in StartupItems.list() } }

    func set(_ item: StartupItem, _ on: Bool) async {
        busy = item.id
        let problem = await Task.detached { StartupItems.setEnabled(item, on) }.value
        busy = nil
        if let problem { Dialog.inform("Could not change “\(item.label)”", problem) }
        load()
    }
}

struct StartupView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let startup = model.startup
        Page(title: "Startup items", subtitle: "Background helpers that start when you log in.") {
            Button("Refresh") { startup.load() }
        } content: {
            RowGroup(title: "Apps that open at login", footnote: "macOS does not let one app list or change another app's login item, so those are managed in System Settings.") {
                Row(symbol: "flame", tint: Design.accent, title: "Pyro") {
                    Toggle("Open Pyro at login", isOn: Binding(get: { model.permissions.opensAtLogin }, set: { model.permissions.setOpensAtLogin($0) })).toggleStyle(.switch).labelsHidden()
                }
                Row(symbol: "gearshape", title: "Every other app", last: true) { Button("Open Login Items") { SystemSettings.loginItems.open() } }
            }
            if let items = startup.scan.value {
                group("Your background helpers", items.filter { $0.scope == .user }, "Turning one off is reversible. The app it belongs to may stop updating or syncing in the background.")
                group("Installed for all users", items.filter { $0.scope != .user }, "These need an administrator to change, so Pyro only shows them.")
            } else { ProgressView().frame(maxWidth: .infinity) }
        }
        .task { startup.load() }
    }

    @ViewBuilder private func group(_ title: String, _ items: [StartupItem], _ note: String) -> some View {
        if items.isEmpty {
            RowGroup(title: title) { Row(title: "None", last: true) { EmptyView() } }
        } else {
            RowGroup(title: title, footnote: note) {
                ForEach(items) { item in
                    Row(symbol: item.broken ? "exclamationmark.triangle" : "gearshape.2", tint: item.broken ? Design.warning : Design.soft,
                        title: item.label, detail: detail(item), last: item.id == items.last?.id) {
                        if model.startup.busy == item.id { ProgressView().controlSize(.small) }
                        if item.canToggle {
                            Toggle(item.label, isOn: Binding(get: { item.enabled }, set: { on in Task { await model.startup.set(item, on) } })).toggleStyle(.switch).labelsHidden()
                        } else {
                            Text(item.enabled ? "On" : "Off").font(.system(size: 12)).foregroundStyle(Design.soft)
                        }
                    }
                    .contextMenu { Button("Show in Finder") { Finder.reveal(item.path) } }
                }
            }
        }
    }

    private func detail(_ i: StartupItem) -> String {
        if i.broken { return "The program it starts no longer exists, so it does nothing." }
        let when = i.staysRunning ? "Kept running" : i.runsAtLogin ? "Runs at login" : "Runs when needed"
        return i.program.isEmpty ? when : "\(when) · \(Finder.pretty(i.program))"
    }
}
