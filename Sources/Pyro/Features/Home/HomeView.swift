import SwiftUI
import PyroCore

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: greeting, subtitle: Date().formatted(.dateTime.weekday(.wide).day().month(.wide))) {
            HStack(alignment: .center, spacing: 28) {
                DragonImage(name: model.focus.isActive ? "reading" : "idle").frame(width: 190, height: 150)
                VStack(alignment: .leading, spacing: 14) {
                    Text(headline).font(.system(size: 20, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        if model.focus.isActive {
                            Button("Show timer") { model.section = .focus }.buttonStyle(.ember)
                        } else {
                            Button("Start \(Prefs.focusMinutes) min focus") { model.startFocus(.focus) }.buttonStyle(.ember)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            RowGroup(title: "Tools") {
                Row(symbol: "keyboard", title: "Clean keyboard", detail: "Blocks key presses while you wipe the keys.") {
                    Button(model.keyboardLocked ? "Unlock" : "Lock keys") { model.toggleKeyboardLock() }
                }
                Row(symbol: "flame", title: "Dragon companion", detail: "Lives on your desktop and keeps you company.", last: true) {
                    Toggle("Show the dragon", isOn: Binding(get: { model.companionVisible }, set: { _ in model.toggleCompanion() }))
                        .toggleStyle(.switch).labelsHidden()
                }
            }
        }
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var headline: String {
        if model.focus.isActive { return "\(model.focus.phase.title) · \(model.focus.display) left" }
        let done = model.focus.completedToday
        if done == 0 { return "Nothing finished yet today. Shall we start?" }
        return "\(done) session\(done == 1 ? "" : "s") done today. Keep the fire going."
    }
}
