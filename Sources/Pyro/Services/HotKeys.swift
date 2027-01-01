import AppKit
import Carbon.HIToolbox
import Observation
import SwiftUI

struct KeyCombo: Codable, Equatable {
    var keyCode: UInt32
    var carbonModifiers: UInt32

    init(keyCode: UInt32, carbonModifiers: UInt32) { self.keyCode = keyCode; self.carbonModifiers = carbonModifiers }

    /// Nil unless Control, Option or Command is held, since a bare letter would break typing everywhere.
    init?(event: NSEvent) {
        let f = event.modifierFlags
        var m = 0
        if f.contains(.command) { m |= cmdKey }
        if f.contains(.option) { m |= optionKey }
        if f.contains(.control) { m |= controlKey }
        guard m != 0 else { return nil }
        if f.contains(.shift) { m |= shiftKey }
        self.init(keyCode: UInt32(event.keyCode), carbonModifiers: UInt32(m))
    }

    var text: String {
        let m = Int(carbonModifiers)
        return (m & controlKey != 0 ? "⌃" : "") + (m & optionKey != 0 ? "⌥" : "") + (m & shiftKey != 0 ? "⇧" : "") + (m & cmdKey != 0 ? "⌘" : "") + Self.name(keyCode)
    }

    private static let special: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_Escape: "⎋", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    /// The character on that key in the current keyboard layout.
    private static func name(_ code: UInt32) -> String {
        if let s = special[Int(code)] { return s }
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return "Key \(code)" }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        var dead: UInt32 = 0, length = 0, chars = [UniChar](repeating: 0, count: 4)
        data.withUnsafeBytes { p in
            _ = UCKeyTranslate(p.bindMemory(to: UCKeyboardLayout.self).baseAddress, UInt16(code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &length, &chars)
        }
        return length > 0 ? String(utf16CodeUnits: chars, count: length).uppercased() : "Key \(code)"
    }
}

/// System-wide shortcuts. These need no permission, and Pyro sees only the exact combinations it registers.
@MainActor @Observable
final class HotKeys {
    private(set) var combos: [String: KeyCombo]
    /// Shortcuts another app already holds.
    private(set) var unavailable: Set<String> = []
    @ObservationIgnored var onPress: ((String) -> Void)?
    @ObservationIgnored private var refs: [String: EventHotKeyRef] = [:]
    @ObservationIgnored private var names: [UInt32: String] = [:]
    @ObservationIgnored private var nextID: UInt32 = 1
    @ObservationIgnored private var handler: EventHandlerRef?
    private static let key = "hotkeys"

    init() {
        let standard = ["palette": KeyCombo(keyCode: UInt32(kVK_Space), carbonModifiers: UInt32(controlKey | optionKey)),
                        "clipboard": KeyCombo(keyCode: UInt32(kVK_ANSI_V), carbonModifiers: UInt32(controlKey | optionKey))]
        combos = UserDefaults.standard.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([String: KeyCombo].self, from: $0) } ?? standard
    }

    func activate() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            let me = Unmanaged<HotKeys>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { if let name = me.names[id.id] { me.onPress?(name) } }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        for name in combos.keys { register(name) }
    }

    func set(_ name: String, _ combo: KeyCombo?) {
        if let ref = refs.removeValue(forKey: name) { UnregisterEventHotKey(ref) }
        unavailable.remove(name)
        if let combo {
            // One combination can only do one thing.
            for (other, c) in combos where c == combo && other != name { set(other, nil) }
        }
        combos[name] = combo
        UserDefaults.standard.set(try? JSONEncoder().encode(combos), forKey: Self.key)
        register(name)
    }

    private func register(_ name: String) {
        guard let c = combos[name] else { return }
        let id = EventHotKeyID(signature: 0x5059_524F, id: nextID)
        names[nextID] = name; nextID += 1
        var ref: EventHotKeyRef?
        if RegisterEventHotKey(c.keyCode, c.carbonModifiers, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref { refs[name] = ref } else { unavailable.insert(name) }
    }
}

/// Click, then press the keys you want. Escape cancels and Delete clears.
struct ShortcutField: View {
    @Environment(AppModel.self) private var model
    let name: String
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 6) {
            if model.hotKeys.unavailable.contains(name) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Design.warning).help("Another app is using this shortcut.")
            }
            Button { recording ? stop() : start() } label: {
                Text(recording ? "Press keys" : model.hotKeys.combos[name]?.text ?? "Add shortcut")
                    .font(.system(size: 12, weight: .medium)).frame(minWidth: 76)
                    .foregroundStyle(model.hotKeys.combos[name] == nil && !recording ? Design.soft : Design.text)
            }
            .controlSize(.small)
        }
        .onDisappear(perform: stop)
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            if Int(e.keyCode) == kVK_Escape { stop(); return nil }
            if Int(e.keyCode) == kVK_Delete { model.hotKeys.set(name, nil); stop(); return nil }
            if let c = KeyCombo(event: e) { model.hotKeys.set(name, c); stop() } else { NSSound.beep() }
            return nil
        }
    }

    private func stop() { recording = false; if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }
}
