import SwiftUI

struct ActionsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Quick actions", subtitle: "One-click jobs. Give any of them a shortcut that works in every app.") {
            Button("Open command bar") { model.palette.show(.everything) }
        } content: {
            RowGroup(title: "Keep awake") {
                Row(symbol: "cup.and.heat.waves", tint: model.keepAwake.active ? Design.accent : Design.soft, title: "Keep the Mac awake", detail: model.keepAwake.status, last: true) {
                    if model.keepAwake.active { Button("Turn off") { model.keepAwake.stop() } } else {
                        Menu("Turn on") {
                            ForEach([30, 60, 120, 300], id: \.self) { m in Button("For \(TimeInterval(m * 60).hoursMinutes)") { model.keepAwake.start(minutes: m) } }
                            Divider()
                            Button("Until I turn it off") { model.keepAwake.start(minutes: nil) }
                        }
                        .fixedSize()
                    }
                }
            }
            let all = QuickActions.all(model)
            ForEach([QuickAction.Group.pyro, .screenshot, .finder, .system, .settings], id: \.self) { group in
                let items = all.filter { $0.group == group && !$0.id.hasPrefix("awake.") }
                RowGroup(title: group.rawValue) {
                    ForEach(items) { a in
                        Row(symbol: a.symbol, title: a.title, detail: a.detail.isEmpty ? nil : a.detail, last: a.id == items.last?.id) {
                            ShortcutField(name: a.id)
                            Button("Run") { a.run() }.controlSize(.small)
                        }
                    }
                }
            }
        }
    }
}
