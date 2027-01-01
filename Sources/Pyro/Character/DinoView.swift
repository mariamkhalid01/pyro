import AppKit
import QuartzCore

enum DragonArt {
    private static var cache: [String: NSImage] = [:]
    /// Keeps the decoded picture, for views that redraw often. Main thread only.
    static func cached(_ name: String) -> NSImage? {
        if let hit = cache[name] { return hit }
        let image = load(name)
        cache[name] = image
        return image
    }
    static func load(_ name: String) -> NSImage? {
        let bundled = Bundle.main.resourceURL?.appendingPathComponent("Art/\(name).png")
        if let bundled = bundled, FileManager.default.fileExists(atPath: bundled.path) { return NSImage(contentsOf: bundled) }
        guard let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Art") else { return nil }
        return NSImage(contentsOf: url)
    }
    static func bitmap(_ image: NSImage?) -> CGImage? {
        guard let image = image else { return nil }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }
}
final class DinoView: NSView {
    enum Mood { case idle, sleeping, happy, walking }
    enum SessionPose { case reading, resting }
    private let idleArt = DragonArt.load("idle")
    private let readingArt = DragonArt.load("reading")
    private let sleepingArt = DragonArt.load("sleeping")
    private let sprite = CALayer()
    private var currentPose: String?
    private var mood: Mood = .idle
    private var active = false
    var guarding = false { didSet { schedule(); updatePose() } }
    private var timer: Timer?
    var isNapping: Bool { mood == .sleeping }
    var sessionPose: SessionPose? { didSet { schedule(); updatePose() } }
    var finalArt: NSImage? { isNapping || sessionPose == .resting ? sleepingArt : sessionPose == .reading ? readingArt : idleArt }
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        sprite.contentsGravity = .resizeAspect
        layer?.addSublayer(sprite)
        updatePose()
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        sprite.frame = bounds.insetBy(dx: 2, dy: 2)
        CATransaction.commit()
    }
    func setActive(_ value: Bool) { active = value; schedule(); if !active { sprite.removeAllAnimations() }; updatePose() }
    func react(_ value: Mood) { guard active || value == .idle else { return }; mood = value; schedule(); updatePose() }
    private func updatePose() {
        let pose = isNapping || sessionPose == .resting ? "sleeping" : sessionPose == .reading ? "reading" : "idle"
        guard pose != currentPose else { return }
        if active, currentPose != nil {
            let fade = CATransition(); fade.type = .fade; fade.duration = 0.32
            fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            sprite.add(fade, forKey: "pose")
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        sprite.contents = DragonArt.bitmap(finalArt)
        CATransaction.commit()
        currentPose = pose
    }
    private func schedule() {
        timer?.invalidate(); timer = nil
        guard active, !guarding, !isNapping, sessionPose == nil else { return }
        let transient = mood == .happy || mood == .walking
        let t = Timer(timeInterval: transient ? 0.7 : 60, repeats: false) { [weak self] _ in self?.react(transient ? .idle : .sleeping) }
        t.tolerance = transient ? 0.05 : 2
        timer = t; RunLoop.main.add(t, forMode: .common)
    }
    deinit { timer?.invalidate() }
}
