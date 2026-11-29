import AppKit
import SwiftUI

final class DinoPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class DinoInteractionView: NSView {
    var onDoubleClick: (() -> Void)?
    var onDragStart: (() -> Void)?
    private var clickTask: DispatchWorkItem?
    var onClick: (() -> Void)?
    var onDragMove: (() -> Void)?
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
        if dragging { onDragMove?(); window?.setFrameOrigin(NSPoint(x: startOrigin.x + dx, y: startOrigin.y + dy)) }
    }
    override func mouseUp(with event: NSEvent) {
        if dragging { onDragEnd?() }
        else if event.clickCount == 2 { clickTask?.cancel(); onDoubleClick?() }
        else { clickTask?.cancel(); let task = DispatchWorkItem { [weak self] in self?.onClick?() }; clickTask = task; DispatchQueue.main.asyncAfter(deadline: .now() + NSEvent.doubleClickInterval, execute: task) }
        dragging = false
    }
    override func rightMouseDown(with event: NSEvent) { clickTask?.cancel(); onContext?(event) }
}
