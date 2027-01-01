import AppKit
import Carbon.HIToolbox
import Observation
import PyroCore

/// Remembers copied text while it is switched on. Off until the user asks for it.
@MainActor @Observable
final class Clipboard {
    private(set) var history: ClipboardHistory
    var enabled: Bool { didSet { UserDefaults.standard.set(enabled, forKey: "clipboardEnabled"); enabled ? begin() : end() } }
    /// Saves the history to disk. Otherwise it is forgotten when Pyro quits.
    var remembers: Bool { didSet { UserDefaults.standard.set(remembers, forKey: "clipboardRemembers"); remembers ? save() : store.clear() } }
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var seen = NSPasteboard.general.changeCount
    @ObservationIgnored private let store = JSONStore<ClipboardHistory>(name: "clipboard")

    init() {
        enabled = UserDefaults.standard.bool(forKey: "clipboardEnabled")
        let keep = UserDefaults.standard.bool(forKey: "clipboardRemembers")
        remembers = keep
        history = keep ? store.load() ?? ClipboardHistory() : ClipboardHistory()
        if enabled { begin() }
    }

    private func begin() {
        guard timer == nil else { return }
        // Start from now: whatever was copied before this was switched on is none of Pyro's business.
        seen = NSPasteboard.general.changeCount
        // macOS has no "clipboard changed" event. Checking a counter is cheap.
        let t = Timer(timeInterval: 0.7, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func end() { timer?.invalidate(); timer = nil }

    private func check() {
        let board = NSPasteboard.general
        guard board.changeCount != seen else { return }
        seen = board.changeCount
        let types = board.pasteboardItems?.flatMap { $0.types.map(\.rawValue) } ?? []
        guard !ClipboardHistory.isPrivate(types: types), let text = board.string(forType: .string) else { return }
        if history.add(text, source: NSWorkspace.shared.frontmostApplication?.localizedName, at: Date()) { save() }
    }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// Copies, then presses Command-V in the app the user is in. Without Accessibility access it only copies.
    func paste(_ text: String) {
        copy(text)
        guard AXIsProcessTrusted() else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            let source = CGEventSource(stateID: .combinedSessionState)
            for down in [true, false] {
                let e = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: down)
                e?.flags = .maskCommand
                e?.post(tap: .cgSessionEventTap)
            }
        }
    }

    func togglePin(_ id: UUID) { history.togglePin(id); save() }
    func remove(_ id: UUID) { history.remove(id); save() }
    func clear() { history.clearUnpinned(); save() }
    private func save() { if remembers { store.save(history) } }
}
