import AppKit
import SwiftUI
import PyroCore

extension RoutineTrigger {
    var text: String {
        switch self {
        case .manual: return "When you run it"
        case .focusStarted: return "When a focus session starts"
        case .focusFinished: return "When a focus session finishes"
        case .pyroOpened: return "When Pyro opens"
        case .schedule(let h, let m, let days):
            let time = (Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()).formatted(date: .omitted, time: .shortened)
            if days.count == 7 { return "Every day at \(time)" }
            if days == [2, 3, 4, 5, 6] { return "Weekdays at \(time)" }
            return days.sorted().map { Calendar.current.shortWeekdaySymbols[$0 - 1] }.joined(separator: ", ") + " at \(time)"
        }
    }
}

struct AutomationsView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: Routine?

    var body: some View {
        let auto = model.automations
        Page(title: "Automations", subtitle: "Put several steps together and run them by hand, by shortcut or on a schedule.") {
            Button("New routine") { editing = Routine(name: "") }.buttonStyle(.ember)
        } content: {
            if !auto.routines.isEmpty {
                RowGroup(title: "Your routines", footnote: "Schedules run while Pyro is open. If the Mac was asleep, a routine still runs if it is less than half an hour late.") {
                    ForEach(auto.routines) { r in
                        Row(symbol: auto.running == r.id ? "play.circle.fill" : "bolt.circle", tint: auto.running == r.id ? Design.ember : .secondary, title: r.name, detail: detail(r), last: r.id == auto.routines.last?.id) {
                            ShortcutField(name: Automations.hotKey(r))
                            if auto.running == r.id { Button("Stop") { auto.stop() }.controlSize(.small) } else { Button("Run") { auto.run(r) }.controlSize(.small) }
                            Button("Edit") { editing = r }.controlSize(.small)
                            Toggle("Enabled", isOn: Binding(get: { r.enabled }, set: { auto.setEnabled(r, $0) })).toggleStyle(.switch).labelsHidden().controlSize(.small)
                                .opacity(r.trigger == .manual ? 0 : 1).disabled(r.trigger == .manual)
                        }
                    }
                }
            }
            RowGroup(title: auto.routines.isEmpty ? "Start with one of these" : "Ideas") {
                ForEach(Routine.templates, id: \.0) { t in
                    Row(symbol: "wand.and.stars", title: t.0, detail: t.1, last: t.0 == Routine.templates.last?.0) {
                        Button("Use") { var r = t.2; r.id = UUID(); editing = r }.controlSize(.small)
                    }
                }
            }
        }
        .sheet(item: $editing) { RoutineEditor(routine: $0).environment(model) }
    }

    private func detail(_ r: Routine) -> String {
        if model.automations.running == r.id { return "Step \(model.automations.stepIndex + 1) of \(r.steps.count)" }
        let last = r.lastRun.map { " · Last run \($0.formatted(.relative(presentation: .named)))" } ?? ""
        return "\(r.trigger.text) · \(r.steps.count.counted("step"))\(last)"
    }
}

private struct RoutineEditor: View {
    private struct Item: Identifiable { let id = UUID(); var step: RoutineStep }
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var routine: Routine
    @State private var items: [Item]

    init(routine: Routine) { _routine = State(initialValue: routine); _items = State(initialValue: routine.steps.map { Item(step: $0) }) }

    private var exists: Bool { model.automations.routines.contains { $0.id == routine.id } }
    private var draft: Routine { var r = routine; r.steps = items.map(\.step); return r }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    TextField("Name", text: $routine.name)
                    Picker("Runs", selection: triggerKind) {
                        Text("When you run it").tag(0); Text("On a schedule").tag(1); Text("When focus starts").tag(2); Text("When focus finishes").tag(3); Text("When Pyro opens").tag(4)
                    }
                    if case .schedule(let h, let m, let days) = routine.trigger {
                        DatePicker("Time", selection: Binding(
                            get: { Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date() },
                            set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); routine.trigger = .schedule(hour: c.hour ?? 9, minute: c.minute ?? 0, weekdays: days) }), displayedComponents: .hourAndMinute)
                        LabeledContent("Days") {
                            HStack(spacing: 4) {
                                ForEach(1...7, id: \.self) { d in
                                    Toggle(Calendar.current.shortWeekdaySymbols[d - 1], isOn: Binding(get: { days.contains(d) }, set: { on in
                                        var s = days; if on { s.insert(d) } else { s.remove(d) }
                                        routine.trigger = .schedule(hour: h, minute: m, weekdays: s)
                                    })).toggleStyle(.button).controlSize(.small)
                                }
                            }
                        }
                    }
                }
                Section("Steps, in order") {
                    ForEach($items) { $item in
                        HStack(spacing: 10) {
                            StepEditor(step: $item.step)
                            Button { move(item.id, -1) } label: { Image(systemName: "chevron.up") }.disabled(items.first?.id == item.id).accessibilityLabel("Move up")
                            Button { move(item.id, 1) } label: { Image(systemName: "chevron.down") }.disabled(items.last?.id == item.id).accessibilityLabel("Move down")
                            Button { items.removeAll { $0.id == item.id } } label: { Image(systemName: "minus.circle") }.accessibilityLabel("Remove step")
                        }
                        .buttonStyle(.borderless)
                    }
                    Menu("Add step") {
                        add("Open an app, file or folder", .open(path: "")); add("Open a website", .website(""))
                        add("Start a focus session", .focus(minutes: 25, label: "")); add("Keep the Mac awake", .keepAwake(minutes: 60))
                        add("Show a reminder", .notify("")); add("Wait", .wait(seconds: 5))
                        add("Run a quick action", .action("dragon.summon")); add("Run an Apple shortcut", .shortcut(""))
                        add("Clean up", .clean([.logs, .temporary]))
                    }
                    .fixedSize()
                }
            }
            .formStyle(.grouped)
            HStack {
                if exists { Button("Delete", role: .destructive) { model.automations.remove(routine); dismiss() } }
                Text(draft.problem ?? "").font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(2)
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { if model.automations.confirmCleaning(draft) { model.automations.save(draft); dismiss() } }
                    .buttonStyle(.ember).keyboardShortcut(.defaultAction).disabled(draft.problem != nil)
            }
            .padding(16)
        }
        .frame(width: 580, height: 520).tint(Design.ember)
        .onAppear { model.automations.loadShortcuts() }
    }

    private var triggerKind: Binding<Int> {
        Binding(get: {
            switch routine.trigger { case .manual: 0; case .schedule: 1; case .focusStarted: 2; case .focusFinished: 3; case .pyroOpened: 4 }
        }, set: { routine.trigger = [.manual, .schedule(hour: 9, minute: 0, weekdays: [2, 3, 4, 5, 6]), .focusStarted, .focusFinished, .pyroOpened][$0] })
    }

    private func add(_ title: String, _ step: RoutineStep) -> some View { Button(title) { items.append(Item(step: step)) } }
    private func move(_ id: UUID, _ by: Int) {
        guard let i = items.firstIndex(where: { $0.id == id }), items.indices.contains(i + by) else { return }
        items.swapAt(i, i + by)
    }
}

private struct StepEditor: View {
    @Environment(AppModel.self) private var model
    @Binding var step: RoutineStep

    var body: some View {
        switch step {
        case .open(let path):
            LabeledContent("Open") {
                Text(path.isEmpty ? "Nothing chosen" : (path as NSString).lastPathComponent).foregroundStyle(.secondary).lineLimit(1)
                Button("Choose…") {
                    let p = NSOpenPanel(); p.canChooseDirectories = true; p.directoryURL = URL(fileURLWithPath: "/Applications")
                    if p.runModal() == .OK, let u = p.url { step = .open(path: u.path) }
                }
                .buttonStyle(.bordered)
            }
        case .website(let a): TextField("Website", text: Binding(get: { a }, set: { step = .website($0) }), prompt: Text("https://"))
        case .focus(let m, let l):
            Stepper("Focus for \(m) min", value: Binding(get: { m }, set: { step = .focus(minutes: $0, label: l) }), in: 5...180, step: 5)
            TextField("Label", text: Binding(get: { l }, set: { step = .focus(minutes: m, label: $0) }), prompt: Text("Optional")).labelsHidden().frame(width: 120)
        case .keepAwake(let m): Stepper("Keep awake for \(m) min", value: Binding(get: { m }, set: { step = .keepAwake(minutes: $0) }), in: 15...600, step: 15)
        case .wait(let s): Stepper("Wait \(s.counted("second"))", value: Binding(get: { s }, set: { step = .wait(seconds: $0) }), in: 1...600)
        case .notify(let t): TextField("Reminder", text: Binding(get: { t }, set: { step = .notify($0) }))
        case .action(let id):
            Picker("Quick action", selection: Binding(get: { id }, set: { step = .action($0) })) {
                // Routines cannot call other routines, so they can never loop.
                ForEach(QuickActions.all(model).filter { $0.group != .routine && $0.id != "keyboard.lock" }) { Text($0.title).tag($0.id) }
            }
        case .shortcut(let n):
            Picker("Shortcut", selection: Binding(get: { n }, set: { step = .shortcut($0) })) {
                Text("Choose").tag("")
                ForEach(Array(Set(model.automations.shortcuts + (n.isEmpty ? [] : [n]))).sorted(), id: \.self) { Text($0).tag($0) }
            }
        case .clean(let kinds):
            LabeledContent("Clean") {
                HStack(spacing: 4) {
                    ForEach(RoutineStep.cleanable) { k in
                        Toggle(k.title, isOn: Binding(get: { kinds.contains(k) }, set: { on in step = .clean(RoutineStep.cleanable.filter { $0 == k ? on : kinds.contains($0) }) })).toggleStyle(.button).controlSize(.small)
                    }
                }
            }
        }
    }
}
