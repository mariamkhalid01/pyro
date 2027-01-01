import SwiftUI
import PyroCore

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var cheers = 0
    @State private var saying: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                scene
                VStack(alignment: .leading, spacing: 32) {
                    thisMac
                    HStack(alignment: .top, spacing: 32) { week; nextReward }
                    shortcuts
                }
                .padding(.horizontal, Design.gutter)
                .frame(maxWidth: 980, alignment: .leading)
            }
            .padding(.bottom, 40)
        }
        .onAppear { model.monitor.watch("home", processes: false) }
        .onDisappear { model.monitor.unwatch("home") }
    }

    // MARK: The scene

    private var scene: some View {
        let c = LairColours.pyro
        return ZStack(alignment: .bottomLeading) {
            LairScene(ledge: 0.17, moon: UnitPoint(x: 0.76, y: 0.45))
            Motes()
            HStack(alignment: .bottom, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(greeting).font(Design.title(38)).accessibilityAddTraits(.isHeader)
                    Text(saying ?? headline).font(.system(size: 15)).foregroundStyle(Color(nsColor: c.text).opacity(0.86)).lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true).contentTransition(.opacity)
                    Group {
                        if model.focus.isActive { Button("Show timer") { model.section = .focus } }
                        else if !model.dragons.new.isEmpty { Button("Try it on") { model.section = .dragon } }
                        else { Button("Focus for \(Prefs.focusMinutes) minutes") { model.startFocus(.focus); cheers += 1 } }
                    }
                    .buttonStyle(.ember).padding(.top, 8)
                }
                .foregroundStyle(Color(nsColor: c.text))
                .frame(maxWidth: 330, alignment: .leading)
                .padding(.bottom, 74)
                Spacer(minLength: 0)
                LivingDragon(pose: model.focus.isActive ? "reading" : model.dragonMood == .sleepy ? "sleeping" : "idle", cheers: cheers)
                    .frame(width: 270, height: 216)
                    .overlay { Color.clear.contentShape(Rectangle()).onTapGesture(perform: greet) }
                    .padding(.bottom, 30).padding(.trailing, 12)
                    .accessibilityElement().accessibilityLabel("\(model.dragonName), your dragon").accessibilityAddTraits(.isButton).accessibilityAction { greet() }
                    .help("Say hello")
            }
            .padding(.horizontal, Design.gutter)
        }
        .frame(height: 340)
        .clipped()
    }

    private func greet() {
        cheers += 1
        withAnimation(.easeOut(duration: 0.2)) { saying = (model.dragonMood.greetings + PyroVoice.sayings).filter { $0 != saying }.randomElement() }
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var headline: String {
        if model.focus.isActive { return "\(model.focus.phase.title), \(model.focus.display) left." }
        if let new = model.dragons.new.last { return "\(model.dragonName) has earned the \(new.title.lowercased())." }
        let done = model.focus.completedToday
        if done == 0 { return "\(model.dragonName) is ready when you are." }
        return "\(done.counted("session")) done today. \(model.dragonMood.line)"
    }

    // MARK: Glances

    private var thisMac: some View {
        HStack(alignment: .top, spacing: 30) {
            if let s = model.monitor.space { glance(s.available.bytes, "free of \(s.total.bytes)", s.usedFraction, .storage) }
            glance(model.monitor.latest.map { $0.cpu.total.formatted(.percent.precision(.fractionLength(0))) } ?? "–", "processor in use", model.monitor.latest?.cpu.total, .monitor)
            glance(model.monitor.latest.map { $0.memory.used.memory } ?? "–", "memory in use", model.monitor.latest?.memory.fraction, .monitor)
            if let b = model.monitor.battery { glance("\(b.percent)%", b.charging ? "battery, charging" : "battery", Double(b.percent) / 100, .monitor) }
        }
    }

    private func glance(_ value: String, _ label: String, _ fraction: Double?, _ section: AppSection) -> some View {
        Button { model.section = section } label: {
            VStack(alignment: .leading, spacing: 10) { Figure(value: value, label: label); ShareBar(fraction: fraction ?? 0) }
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityHint("Opens \(section.title)")
    }

    private var week: some View {
        let days = model.focus.stats.lastDays(7, from: model.focus.now), top = max(1500, days.map(\.seconds).max() ?? 0)
        return VStack(alignment: .leading, spacing: 14) {
            Heading("Your week")
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(days) { d in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4).fill(d.seconds > 0 ? Design.accent : Design.text.opacity(0.12)).frame(height: max(4, 66 * d.seconds / top))
                        Text(d.day.formatted(.dateTime.weekday(.narrow))).font(.system(size: 11, weight: Calendar.current.isDateInToday(d.day) ? .bold : .regular)).foregroundStyle(Design.soft)
                    }
                    .frame(maxWidth: .infinity)
                    .help("\(d.day.formatted(.dateTime.weekday(.wide))): \(d.seconds.hoursMinutes)")
                    .accessibilityElement().accessibilityLabel(d.day.formatted(.dateTime.weekday(.wide))).accessibilityValue(d.seconds.hoursMinutes)
                }
            }
            .frame(height: 88, alignment: .bottom)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var nextReward: some View {
        let p = model.dragonProgress
        Button { model.section = .dragon } label: {
            HStack(spacing: 18) {
                if let item = model.dragons.new.last ?? p.next {
                    AccessoryImage(item: item, earned: p.has(item)).frame(width: 92, height: 92).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Heading(p.has(item) ? "New: \(item.title.lowercased())" : "Next: \(item.title.lowercased())")
                        Text(item.detail).font(.system(size: 12.5)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true)
                        Text(p.has(item) ? "Open Pyro to put it on." : "\(p.remaining(item).counted("more session", "more sessions")).").font(.system(size: 12.5, weight: .medium)).foregroundStyle(Design.text)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) { Heading("The wardrobe is full"); Text("\(model.dragonName) has earned all \(Accessory.allCases.count) accessories.").font(.system(size: 12.5)).foregroundStyle(Design.soft) }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var shortcuts: some View {
        RowGroup(title: "Quick jobs") {
            Row(symbol: "sparkles", title: "Clear out junk", detail: junkDetail) { Button(model.junk.scan.value == nil ? "Scan" : "Review") { if model.junk.scan.value == nil { model.junk.start() }; model.section = .junk } }
            if let routine = model.automations.routines.first {
                Row(symbol: "bolt.circle", title: routine.name, detail: routine.trigger.text) { Button("Run") { model.automations.run(routine) } }
            }
            Row(symbol: "keyboard", title: "Clean the keyboard", detail: "Blocks key presses while you wipe the keys.") {
                Button(model.lock.active ? "Unlock" : "Lock keys") { model.toggleKeyboardLock() }
            }
            Row(symbol: "cup.and.heat.waves", tint: model.keepAwake.active ? Design.accent : nil, title: "Keep the Mac awake", detail: model.keepAwake.status, last: true) {
                Toggle("Keep the Mac awake", isOn: Binding(get: { model.keepAwake.active }, set: { $0 ? model.keepAwake.start(minutes: nil) : model.keepAwake.stop() })).toggleStyle(.fire).labelsHidden()
            }
        }
    }

    private var junkDetail: String {
        if model.junk.scan.isRunning { return "Scanning now" }
        guard let r = model.junk.scan.value else { return "See what can go. Nothing is removed until you choose." }
        return "\(r.items.reduce(Int64(0)) { $0 + $1.bytes }.bytes) found in the last scan."
    }
}
