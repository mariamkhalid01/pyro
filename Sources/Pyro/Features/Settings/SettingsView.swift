import SwiftUI
import PyroCore

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettings().tabItem { Label("General", systemImage: "gearshape") }
            FocusSettings().tabItem { Label("Focus", systemImage: "timer") }
            ShortcutSettings().tabItem { Label("Shortcuts", systemImage: "command") }
            PermissionSettings().tabItem { Label("Permissions", systemImage: "hand.raised") }
        }
        .padding(.top, 10)
        .frame(width: 520, height: 470)
        .tint(Design.ember)
    }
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

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: $appearance) {
                    ForEach(Appearance.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .onChange(of: appearance) { _, new in new.apply() }
                Toggle("Open Pyro at login", isOn: Binding(get: { model.permissions.opensAtLogin }, set: { model.permissions.setOpensAtLogin($0) }))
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
                Text("Everything Pyro saves stays on this Mac. There is no account, no analytics and no tracking.").foregroundStyle(.secondary).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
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
                Text("Counts only time you are using the Mac, and stays quiet during focus sessions.").foregroundStyle(.secondary).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            Section {
                LabeledContent("History") {
                    Button("Clear…", role: .destructive) {
                        if Dialog.confirm("Clear focus history?", "All saved sessions and your streak will be removed. This cannot be undone.", action: "Clear history", destructive: true) { model.focus.clearHistory() }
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
                Text("Click a shortcut, then press new keys. Delete removes it. The Quick actions page has a shortcut for everything else.").foregroundStyle(.secondary).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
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
                Text("All are optional. Pyro works without them and tells you what it could not see.").foregroundStyle(.secondary).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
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
                Text(why).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if granted {
                Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(Design.teal).font(.system(size: 12))
            } else {
                Button("Allow…", action: request)
            }
        }
    }
}
