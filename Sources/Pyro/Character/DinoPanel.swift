import AppKit
import SwiftUI

final class DinoPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// A clear, borderless panel that floats over every space and never takes focus.
    static func floating(size: NSSize) -> DinoPanel {
        let p = DinoPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        return p
    }
}

final class DinoInteractionView: NSView {
    var onDoubleClick: (() -> Void)?
    var onDragStart: (() -> Void)?
    private var clickTask: DispatchWorkItem?
    var onClick: (() -> Void)?
    var onDragEnd: (() -> Void)?
    var onContext: ((NSEvent) -> Void)?
    private var startMouse = NSPoint.zero
    private var startOrigin = NSPoint.zero
    private var dragging = false
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        startMouse = NSEvent.mouseLocation
        startOrigin = window?.frame.origin ?? .zero
        dragging = false
    }
    override func mouseDragged(with event: NSEvent) {
        let now = NSEvent.mouseLocation
        let dx = now.x - startMouse.x, dy = now.y - startMouse.y
        if hypot(dx, dy) > 4 && !dragging { dragging = true; clickTask?.cancel(); onDragStart?() }
        if dragging { window?.setFrameOrigin(NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy)) }
    }
    override func mouseUp(with event: NSEvent) {
        if dragging { onDragEnd?() }
        else if event.clickCount == 2 { clickTask?.cancel(); onDoubleClick?() }
        else { clickTask?.cancel(); let task = DispatchWorkItem { [weak self] in self?.onClick?() }; clickTask = task; DispatchQueue.main.asyncAfter(deadline: .now() + NSEvent.doubleClickInterval, execute: task) }
        dragging = false
    }
    override func rightMouseDown(with event: NSEvent) { clickTask?.cancel(); onContext?(event) }
}
