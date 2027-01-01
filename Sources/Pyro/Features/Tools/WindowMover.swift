import AppKit
import ApplicationServices
import PyroCore
import SwiftUI

/// Moves the front window of whichever app is in use, through the Accessibility API.
@MainActor
final class WindowMover {
    private var before: [pid_t: CGRect] = [:]

    func move(_ place: WindowPlace) { change { screen, window in place.frame(in: screen, window: window) } }

    /// Puts the front window back where it was before Pyro last moved it.
    func restore() {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier, let old = before[pid] else { NSSound.beep(); return }
        change(remember: false) { _, _ in old }
        before[pid] = nil
    }

    /// Moves the front window to the next display, keeping its relative size and position.
    func nextDisplay() {
        let all = NSScreen.screens
        guard all.count > 1 else { Dialog.inform("Only one display", "Connect another display to move windows between them."); return }
        change { [self] screen, window in
            let areas = all.map(area)
            let i = areas.firstIndex(of: screen) ?? 0, to = areas[(i + 1) % areas.count]
            let sx = to.width / screen.width, sy = to.height / screen.height
            return CGRect(x: to.minX + (window.minX - screen.minX) * sx, y: to.minY + (window.minY - screen.minY) * sy, width: window.width * sx, height: window.height * sy)
        }
    }

    private func area(_ s: NSScreen) -> CGRect { WindowPlace.flip(s.visibleFrame, mainScreenHeight: NSScreen.screens[0].frame.height) }

    private func change(remember: Bool = true, _ target: (CGRect, CGRect) -> CGRect) {
        guard let app = NSWorkspace.shared.frontmostApplication, !NSScreen.screens.isEmpty else { return }
        let height = NSScreen.screens[0].frame.height
        // Pyro can move its own window directly.
        if app.processIdentifier == ProcessInfo.processInfo.processIdentifier {
            guard let w = NSApp.mainWindow, let s = w.screen else { return }
            let now = WindowPlace.flip(w.frame, mainScreenHeight: height)
            if remember { before[app.processIdentifier] = now }
            w.setFrame(WindowPlace.flip(target(area(s), now), mainScreenHeight: height), display: true, animate: true)
            return
        }
        guard AXIsProcessTrusted() else {
            if Dialog.confirm("Pyro needs Accessibility access", "macOS asks for this before one app may move another app's windows. Allow Pyro in the settings page that opens, then try again.", action: "Open settings") { SystemSettings.accessibility.open() }
            return
        }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        // An app that has hung must not hang Pyro as well.
        AXUIElementSetMessagingTimeout(element, 1)
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &ref) == .success, let ref, CFGetTypeID(ref) == AXUIElementGetTypeID() else { NSSound.beep(); return }
        let window = ref as! AXUIElement
        guard let now = frame(window) else { NSSound.beep(); return }
        let areas = NSScreen.screens.map(area)
        func overlap(_ r: CGRect) -> CGFloat { let i = r.intersection(now); return i.isNull ? 0 : i.width * i.height }
        let screen = areas.max { overlap($0) < overlap($1) }!
        if remember { before[app.processIdentifier] = now }
        let to = target(screen, now)
        // Size, move, size: some apps limit their size to what fits at the old position.
        set(window, size: to.size); set(window, origin: to.origin); set(window, size: to.size)
    }

    private func frame(_ w: AXUIElement) -> CGRect? {
        var p: CFTypeRef?, s: CFTypeRef?
        guard AXUIElementCopyAttributeValue(w, kAXPositionAttribute as CFString, &p) == .success, AXUIElementCopyAttributeValue(w, kAXSizeAttribute as CFString, &s) == .success,
              let p, let s, CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(p as! AXValue, .cgPoint, &origin), AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }
    private func set(_ w: AXUIElement, origin: CGPoint) { var v = origin; if let a = AXValueCreate(.cgPoint, &v) { AXUIElementSetAttributeValue(w, kAXPositionAttribute as CFString, a) } }
    private func set(_ w: AXUIElement, size: CGSize) { var v = size; if let a = AXValueCreate(.cgSize, &v) { AXUIElementSetAttributeValue(w, kAXSizeAttribute as CFString, a) } }
}

struct WindowsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Page(title: "Windows", subtitle: "Tidy the front window of any app with a shortcut, or by name from the command bar.") {
            Button("Use suggested shortcuts") { suggest() }
        } content: {
            if !model.permissions.accessibility {
                RowGroup { PermissionRow(title: "Accessibility access", why: "macOS asks for this before one app may move another app's windows.", granted: false) { model.permissions.askForAccessibility() }.padding(14) }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 290), spacing: 12)], spacing: 12) {
                ForEach(WindowPlace.allCases) { p in tile(p.title, "window.\(p.rawValue)") { Picture(unit: p.unit ?? CGRect(x: 0.22, y: 0.2, width: 0.56, height: 0.6)) } }
                tile("Put it back", "window.restore") { Image(systemName: "arrow.uturn.backward").foregroundStyle(Design.soft) }
                tile("Next display", "window.display") { Image(systemName: "rectangle.on.rectangle").foregroundStyle(Design.soft) }
            }
            Text("Suggested shortcuts use Control and Option with the arrow keys, Return, C and Delete. Any you have already set are kept.").font(.system(size: 11)).foregroundStyle(Design.soft)
        }
        .onAppear { model.permissions.refresh() }
    }

    private func tile(_ title: String, _ id: String, @ViewBuilder picture: () -> some View) -> some View {
        HStack(spacing: 12) {
            picture().frame(width: 38, height: 26)
            Text(title).font(.system(size: 13)).lineLimit(1)
            Spacer(minLength: 4)
            ShortcutField(name: id)
        }
        .padding(10).background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
        .overlay(RoundedRectangle(cornerRadius: Design.radius).strokeBorder(Design.hairline))
    }

    private func suggest() {
        // Key codes: arrows 123-126, Return 36, C 8, Delete 51.
        let keys: [(String, UInt32)] = [("left", 123), ("right", 124), ("bottom", 125), ("top", 126), ("fill", 36), ("center", 8), ("restore", 51)]
        for (id, code) in keys {
            let combo = KeyCombo(keyCode: code, carbonModifiers: 0x1800)
            if model.hotKeys.combos["window.\(id)"] == nil, !model.hotKeys.combos.values.contains(combo) { model.hotKeys.set("window.\(id)", combo) }
        }
    }

    private struct Picture: View {
        let unit: CGRect
        var body: some View {
            GeometryReader { g in
                RoundedRectangle(cornerRadius: 4).strokeBorder(Color.secondary.opacity(0.6))
                RoundedRectangle(cornerRadius: 2).fill(Design.accent)
                    .frame(width: unit.width * (g.size.width - 6), height: unit.height * (g.size.height - 6))
                    .offset(x: 3 + unit.minX * (g.size.width - 6), y: 3 + unit.minY * (g.size.height - 6))
            }
            .accessibilityHidden(true)
        }
    }
}
