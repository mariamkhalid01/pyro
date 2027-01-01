import SwiftUI
import PyroCore

struct SettingsView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case general = "General", focus = "Focus", shortcuts = "Shortcuts", birthday = "Birthday", access = "Access"
        var id: String { rawValue }
        var symbol: String { switch self { case .general: "gearshape"; case .focus: "timer"; case .shortcuts: "command"; case .birthday: "birthday.cake"; case .access: "hand.raised" } }
    }
    @State var tab = Tab.general

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(Tab.allCases) { t in
                    Button { tab = t } label: {
                        VStack(spacing: 5) { Image(systemName: t.symbol).font(.system(size: 17)).frame(height: 20); Text(t.rawValue).font(.system(size: 11.5, weight: .medium)) }
                            .foregroundStyle(tab == t ? Design.accent : Design.soft)
                            .frame(width: 84, height: 52)
                            .background(tab == t ? Design.lift : .clear, in: RoundedRectangle(cornerRadius: 10)).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(tab == t ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity).padding(.top, 34).padding(.bottom, 10).background(Design.deep)
            Group {
                switch tab {
                case .general: GeneralSettings()
                case .focus: FocusSettings()
                case .shortcuts: ShortcutSettings()
                case .birthday: BirthdaySettings()
                case .access: PermissionSettings()
                }
            }
            .scrollContentBackground(.hidden).toggleStyle(FireSwitchStyle(labelled: true))
        }
        .ignoresSafeArea(.container, edges: .top)
        .frame(width: 540, height: 520)
        .background(Design.ground)
        .pyroStyle()
    }
}

private struct BirthdaySettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var c = model.celebrations
        let date = c.birthday.date ?? YearlyDate(month: 1, day: 1), known = c.birthday.date != nil
        Form {
            Section {
                Toggle("Celebrate my birthday", isOn: $c.birthday.enabled)
                if c.birthday.enabled {
                    TextField("What should Pyro call you?", text: $c.birthday.name, prompt: Text("Optional"))
                    LabeledContent("Birthday") {
                        HStack {
                            Picker("Month", selection: Binding(get: { known ? date.month : 0 }, set: { c.birthday.date = $0 == 0 ? nil : YearlyDate(month: $0, day: date.day) })) {
                                Text("Not set").tag(0)
                                ForEach(1...12, id: \.self) { Text(Calendar.current.monthSymbols.count == 12 ? DateFormatter().monthSymbols[$0 - 1] : "\($0)").tag($0) }
                            }
                            if known {
                                Picker("Day", selection: Binding(get: { date.day }, set: { c.birthday.date = YearlyDate(month: date.month, day: $0) })) {
                                    ForEach(1...YearlyDate.days(in: date.month), id: \.self) { Text("\($0)").tag($0) }
                                }
                            }
                        }
                        .labelsHidden().fixedSize()
                    }
                }
            } footer: {
                note("On the day, your dragon puts on fireworks once. It waits until you are at the Mac and not in a focus session, never takes the keyboard, and lets clicks through. The date is kept on this Mac only.")
            }
            Section {
                HStack { Text("See it now"); Spacer(); Button(c.playing ? "Stop" : "Play the celebration") { c.playing ? c.stop() : c.replay() } }
            }
        }
        .formStyle(.grouped)
    }
}

@MainActor private func note(_ text: String) -> some View {
    Text(text).font(.system(size: 11.5)).foregroundStyle(Design.soft).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
}

enum Appearance: String, CaseIterable {
    case dark, light, system
    var title: String { rawValue.capitalized }
    @MainActor func apply() {
        switch self {
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .system: NSApp.appearance = nil
        }
    }
}

private struct GeneralSettings: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Prefs.Key.appearance) private var appearance = Appearance.dark
    @AppStorage(Prefs.Key.lairFollowsDragon) private var follows = true

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: $appearance) {
                    ForEach(Appearance.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .onChange(of: appearance) { _, new in new.apply() }
                Toggle("Open Pyro at login", isOn: Binding(get: { model.permissions.opensAtLogin }, set: { model.permissions.setOpensAtLogin($0) }))
                Toggle("Dress the app to match the dragon", isOn: $follows).onChange(of: follows) { model.applyDragon() }
                Toggle("Show the dragon on the desktop", isOn: Binding(get: { model.companionVisible }, set: { _ in model.toggleCompanion() }))
            }
            Section {
                LabeledContent("Your data") {
                    Button("Show in Finder") {
                        try? FileManager.default.createDirectory(at: PyroPaths.support, withIntermediateDirectories: true)
                        NSWorkspace.shared.activateFileViewerSelecting([PyroPaths.support])
                    }
                }
            } footer: {
                note("Everything Pyro saves stays on this Mac. There is no account, no analytics and no tracking.")
            }
        }
        .formStyle(.grouped)
    }
}

private struct FocusSettings: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Prefs.Key.focusMinutes) private var focusMinutes = 25
    @AppStorage(Prefs.Key.breakMinutes) private var breakMinutes = 5
    @AppStorage(Prefs.Key.longBreakMinutes) private var longBreak = 15
    @AppStorage(Prefs.Key.longBreakEvery) private var every = 4
    @AppStorage(Prefs.Key.autoStartBreaks) private var autoBreaks = false
    @AppStorage(Prefs.Key.focusSound) private var sound = true
    @AppStorage(Prefs.Key.breakReminderMinutes) private var reminder = 0

    var body: some View {
        Form {
            Section("Lengths") {
                Stepper("Focus: \(focusMinutes) min", value: $focusMinutes, in: 1...180)
                Stepper("Break: \(breakMinutes) min", value: $breakMinutes, in: 1...180)
                Stepper("Long break: \(longBreak) min", value: $longBreak, in: 1...180)
                Stepper("Long break after \(every) sessions", value: $every, in: 2...12)
            }
            Section {
                Toggle("Start breaks automatically", isOn: $autoBreaks)
                Toggle("Play a sound when a session ends", isOn: $sound)
            }
            Section {
                Picker("Remind me to take a break", selection: $reminder) {
                    Text("Never").tag(0)
                    ForEach([20, 30, 45, 60, 90], id: \.self) { Text("After \($0) min at the Mac").tag($0) }
                }
                .onChange(of: reminder) { model.breaks.applyPreferences() }
            } footer: {
                note("Counts only time you are using the Mac, and stays quiet during focus sessions.")
            }
            Section {
                LabeledContent("History") {
                    Button("Clear…", role: .destructive) {
                        if Dialog.confirm("Clear focus history?", "All saved sessions and your streak will be removed. This cannot be undone. Your dragons and treasure stay.", action: "Clear history", destructive: true) { model.dragons.clearHistory() }
                    }
                    .disabled(model.focus.records.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct ShortcutSettings: View {
    @AppStorage(Prefs.Key.lockSeconds) private var lockSeconds = 60
    var body: some View {
        Form {
            Section {
                LabeledContent("Command bar") { ShortcutField(name: "palette") }
                LabeledContent("Clipboard history") { ShortcutField(name: "clipboard") }
                LabeledContent("Start focus session") { ShortcutField(name: "focus.start") }
                LabeledContent("Clean keyboard") { ShortcutField(name: "keyboard.lock") }
            } footer: {
                note("Click a shortcut, then press new keys. Delete removes it. The Quick actions page has a shortcut for everything else.")
            }
            Section {
                Picker("Lock the keyboard for", selection: $lockSeconds) { ForEach([30, 60, 120, 300], id: \.self) { Text(TimeInterval($0).spoken).tag($0) } }
            }
        }
        .formStyle(.grouped)
    }
}

private struct PermissionSettings: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Form {
            Section {
                PermissionRow(title: "Accessibility", why: "Lets Pyro lock the keyboard for cleaning, move windows and paste for you.",
                              granted: model.permissions.accessibility) { model.permissions.askForAccessibility() }
                PermissionRow(title: "Full Disk Access", why: "Lets scans see folders macOS protects, such as Safari's cache and the Trash.",
                              granted: model.permissions.fullDisk) { SystemSettings.fullDisk.open() }
                PermissionRow(title: "Screen Recording", why: "Needed for screenshots and for copying text off the screen.",
                              granted: model.permissions.screen) { CGRequestScreenCaptureAccess(); SystemSettings.screenRecording.open() }
            } footer: {
                note("All are optional. Pyro works without them and tells you what it could not see.")
            }
        }
        .formStyle(.grouped)
        .onAppear { model.permissions.refresh() }
    }
}

struct PermissionRow: View {
    let title: String
    let why: String
    let granted: Bool
    let request: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(why).font(.system(size: 11)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if granted {
                Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(Design.good).font(.system(size: 12))
            } else {
                Button("Allow…", action: request)
            }
        }
    }
}
