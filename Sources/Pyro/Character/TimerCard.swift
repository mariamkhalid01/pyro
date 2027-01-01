import AppKit

private final class CardButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class TimerCard: NSView {
    var onDragStart: (() -> Void)?
    var onDragEnd: (() -> Void)?
    private var dragged = false
    private var mouseStart = NSPoint.zero
    private var windowStart = NSPoint.zero
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let hit = super.hitTest(point) else { return nil }
        if hit === pause || hit === cancel { return hit }
        return self
    }
    override func mouseDown(with event: NSEvent) {
        mouseStart = NSEvent.mouseLocation
        windowStart = window?.frame.origin ?? .zero
        dragged = false
    }
    override func mouseDragged(with event: NSEvent) {
        let now = NSEvent.mouseLocation
        let dx = now.x - mouseStart.x, dy = now.y - mouseStart.y
        if !dragged && hypot(dx, dy) > 4 { dragged = true; onDragStart?() }
        if dragged { window?.setFrameOrigin(NSPoint(x: windowStart.x + dx, y: windowStart.y + dy)) }
    }
    override func mouseUp(with event: NSEvent) {
        if dragged { onDragEnd?() }; dragged = false
    }
    var onPause: (() -> Void)?
    var onCancel: (() -> Void)?
    private let heading = NSTextField(labelWithString: "Focus session")
    private let countdown = NSTextField(labelWithString: "25:00")
    private let track = NSView()
    private let fill = NSView()
    private let pause = CardButton()
    private let cancel = CardButton()
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 15
        layer?.borderWidth = 1
        heading.font = .systemFont(ofSize: 12, weight: .medium)
        heading.alignment = .center
        heading.frame = NSRect(x: 10, y: 108, width: 224, height: 18)
        countdown.font = .monospacedDigitSystemFont(ofSize: 32, weight: .semibold)
        countdown.alignment = .center
        countdown.frame = NSRect(x: 10, y: 60, width: 224, height: 42)
        track.frame = NSRect(x: 14, y: 49, width: 216, height: 5)
        track.wantsLayer = true; track.layer?.cornerRadius = 2.5
        fill.frame = track.bounds; fill.wantsLayer = true; fill.layer?.cornerRadius = 2.5
        track.addSubview(fill)
        configure(pause, title: "Pause", symbol: "pause.circle", action: #selector(pausePressed), x: 12)
        configure(cancel, title: "End", symbol: "stop.circle", action: #selector(cancelPressed), x: 124)
        [heading, countdown, track, pause, cancel].forEach { addSubview($0) }
        applyColours()
    }
    /// Takes on the colours of the dragon on duty.
    func applyColours() {
        layer?.backgroundColor = PyroTheme.surface.cgColor
        layer?.borderColor = PyroTheme.border.cgColor
        heading.textColor = PyroTheme.flame
        countdown.textColor = PyroTheme.cream
        track.layer?.backgroundColor = PyroTheme.track.cgColor
        fill.layer?.backgroundColor = PyroTheme.flame.cgColor
        pause.contentTintColor = PyroTheme.cream; cancel.contentTintColor = PyroTheme.cream
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    private func configure(_ button: NSButton, title: String, symbol: String, action: Selector, x: CGFloat) {
        button.frame = NSRect(x: x, y: 10, width: 108, height: 30)
        button.isBordered = false; button.title = title
        button.font = .systemFont(ofSize: 13, weight: .medium)
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        button.imagePosition = .imageLeft
        button.target = self; button.action = action
    }
    func update(title: String, time: String, progress: Double, paused: Bool) {
        heading.stringValue = paused ? "Paused" : title
        countdown.stringValue = time
        fill.frame.size.width = track.bounds.width * CGFloat(progress)
        let label = paused ? "Resume" : "Pause"
        if pause.title != label {
            pause.title = label
            pause.image = NSImage(systemSymbolName: paused ? "play.circle" : "pause.circle", accessibilityDescription: label)
        }
    }
    @objc private func pausePressed() { onPause?() }
    @objc private func cancelPressed() { onCancel?() }
}
