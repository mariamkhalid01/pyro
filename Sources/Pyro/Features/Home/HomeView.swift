import SwiftUI
import PyroCore

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: greeting, subtitle: Date().formatted(.dateTime.weekday(.wide).day().month(.wide))) {
            HStack(alignment: .center, spacing: 28) {
                DragonImage(name: model.focus.isActive ? "reading" : model.dragonMood == .sleepy ? "sleeping" : "idle").frame(width: 190, height: 150).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 14) {
                    Text(headline).font(.system(size: 20, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        if model.focus.isActive {
                            Button("Show timer") { model.section = .focus }.buttonStyle(.ember)
                        } else {
                            Button("Start \(Prefs.focusMinutes) min focus") { model.startFocus(.focus) }.buttonStyle(.ember)
                        }
                        Button("Command bar \(model.hotKeys.combos["palette"]?.text ?? "")") { model.palette.show(.everything) }.controlSize(.large)
                    }
                }
                Spacer(minLength: 0)
            }
            thisMac
            RowGroup(title: "Worth a look") {
                Row(symbol: "sparkles", title: "Junk cleaner", detail: junkDetail) { Button(model.junk.scan.value == nil ? "Scan" : "Review") { if model.junk.scan.value == nil { model.junk.start() }; model.section = .junk } }
                if let routine = model.automations.routines.first {
                    Row(symbol: "bolt.circle", title: routine.name, detail: routine.trigger.text) { Button("Run") { model.automations.run(routine) } }
                }
                Row(symbol: "keyboard", title: "Clean keyboard", detail: "Blocks key presses while you wipe the keys.") {
                    Button(model.lock.active ? "Unlock" : "Lock keys") { model.toggleKeyboardLock() }
                }
                Row(symbol: "cup.and.heat.waves", title: "Keep the Mac awake", detail: model.keepAwake.status, last: true) {
                    Toggle("Keep the Mac awake", isOn: Binding(get: { model.keepAwake.active }, set: { $0 ? model.keepAwake.start(minutes: nil) : model.keepAwake.stop() })).toggleStyle(.switch).labelsHidden()
                }
            }
        }
        .onAppear { model.monitor.watch("home", processes: false) }
        .onDisappear { model.monitor.unwatch("home") }
    }

    private var thisMac: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("This Mac").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 36) {
                if let s = model.monitor.space { glance(s.available.bytes, "free of \(s.total.bytes)", s.usedFraction, .storage) }
                glance(model.monitor.latest.map { $0.cpu.total.formatted(.percent.precision(.fractionLength(0))) } ?? "–", "processor in use", model.monitor.latest?.cpu.total, .monitor)
                glance(model.monitor.latest.map { $0.memory.used.bytes } ?? "–", "memory in use", model.monitor.latest?.memory.fraction, .monitor)
                if let b = model.monitor.battery { glance("\(b.percent)%", b.charging ? "battery, charging" : "battery", Double(b.percent) / 100, .monitor) }
            }
        }
    }

    private func glance(_ value: String, _ label: String, _ fraction: Double?, _ section: AppSection) -> some View {
        Button { model.section = section } label: {
            VStack(alignment: .leading, spacing: 8) { Figure(value: value, label: label); ShareBar(fraction: fraction ?? 0) }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityHint("Opens \(section.title)")
    }

    private var junkDetail: String {
        if model.junk.scan.isRunning { return "Scanning now" }
        guard let r = model.junk.scan.value else { return "See what can be cleared. Nothing is removed until you choose." }
        return "\(r.items.reduce(Int64(0)) { $0 + $1.bytes }.bytes) found in the last scan."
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
        return "\(done.counted("session")) done today. Keep the fire going."
    }
}
