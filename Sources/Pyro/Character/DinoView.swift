import AppKit
import PyroCore
import QuartzCore

/// The animated dragon. It moves in short gestures with long rests in between, so it costs almost nothing while idle.
final class DinoView: NSView {
    enum Mood { case idle, sleeping, happy, walking, celebrating }
    enum SessionPose { case reading, resting }

    private let sprite = CALayer()
    private let effects = CAEmitterLayer()
    private var currentArt: String?
    private var mood: Mood = .idle
    private var active = false
    private var timer: Timer?
    private var gestureTimer: Timer?

    var guarding = false { didSet { schedule(); updatePose() } }
    var sessionPose: SessionPose? { didSet { schedule(); updatePose() } }
    var look: DragonLook = .ember { didSet { if look != oldValue { updatePose() } } }
    var effect: DragonEffect = .none { didSet { if effect != oldValue { updateEffect() } } }
    var lively = true { didSet { scheduleGesture() } }
    var isNapping: Bool { mood == .sleeping }

    private var still: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || !lively }

    private var pose: String {
        if mood == .celebrating { return "fire" }
        if isNapping || sessionPose == .resting { return "sleeping" }
        return sessionPose == .reading ? "reading" : "idle"
    }
    var finalArt: NSImage? { DragonArt.image(pose, look: look) }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = false
        sprite.contentsGravity = .resizeAspect
        sprite.minificationFilter = .trilinear
        // Breathing and bouncing should push up from the feet.
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        effects.birthRate = 0
        layer?.addSublayer(effects)
        layer?.addSublayer(sprite)
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        setAccessibilityLabel("Dragon companion")
        updatePose()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let r = bounds.insetBy(dx: 2, dy: 2)
        sprite.bounds = CGRect(origin: .zero, size: r.size)
        sprite.position = CGPoint(x: r.midX, y: r.minY)
        effects.frame = bounds
        effects.emitterPosition = CGPoint(x: bounds.midX, y: effect == .snow ? bounds.maxY : bounds.height * 0.25)
        effects.emitterSize = CGSize(width: bounds.width * 0.8, height: 4)
        effects.emitterShape = .line
        CATransaction.commit()
    }

    func setActive(_ value: Bool) {
        active = value
        if !active { sprite.removeAllAnimations() }
        schedule(); updatePose(); updateEffect()
    }

    func react(_ value: Mood) {
        guard active || value == .idle else { return }
        mood = value
        schedule(); updatePose()
        guard !still, active else { return }
        switch value {
        case .happy: bounce(times: 2, height: 9)
        case .celebrating: bounce(times: 3, height: 7); burst()
        case .walking: wobble()
        case .idle: sprite.removeAnimation(forKey: "gesture")
        case .sleeping: break
        }
    }

    // MARK: Pose

    private func updatePose() {
        let art = pose + "/" + look.rawValue
        guard art != currentArt else { return }
        if active, currentArt != nil {
            let fade = CATransition(); fade.type = .fade; fade.duration = 0.3
            sprite.add(fade, forKey: "pose")
        }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        sprite.contents = DragonArt.bitmap(finalArt)
        CATransaction.commit()
        currentArt = art
    }

    /// Moves on from short moods, and dozes off after a quiet minute or so.
    private func schedule() {
        timer?.invalidate(); timer = nil
        defer { scheduleGesture() }
        guard active, !guarding, !isNapping else { return }
        let wait: TimeInterval
        switch mood {
        case .celebrating: wait = 2.6
        case .happy: wait = 1.2
        case .walking: return
        default:
            if sessionPose != nil { return }
            wait = 90
        }
        let short = mood != .idle
        let t = Timer(timeInterval: wait, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.react(short ? .idle : .sleeping) } }
        t.tolerance = short ? 0.05 : 5
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }

    // MARK: Gestures

    private func scheduleGesture() {
        gestureTimer?.invalidate(); gestureTimer = nil
        guard active, !still else { return }
        let t = Timer(timeInterval: .random(in: 7...15), repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.gesture() } }
        t.tolerance = 3
        gestureTimer = t
        RunLoop.main.add(t, forMode: .common)
    }

    private func gesture() {
        if mood == .idle || isNapping {
            let calm = isNapping || sessionPose != nil || guarding
            switch calm ? 0 : Int.random(in: 0...4) {
            case 0, 1: breathe()
            case 2: bounce(times: 1, height: 5)
            case 3: wobble()
            default: glance()
            }
        }
        scheduleGesture()
    }

    private func play(_ keyPath: String, _ values: [Any], seconds: Double, repeats: Float = 1) {
        let a = CAKeyframeAnimation(keyPath: keyPath)
        a.values = values; a.duration = seconds; a.repeatCount = repeats
        a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: values.count - 1)
        sprite.add(a, forKey: "gesture")
    }

    private func breathe() { play("transform.scale.y", [1, 1.035, 1], seconds: 2.6, repeats: 2) }
    private func wobble() { play("transform.rotation.z", [0, 0.05, -0.05, 0.03, 0], seconds: 0.9) }
    private func bounce(times: Float, height: CGFloat) { play("transform.translation.y", [0, height, 0], seconds: 0.36, repeats: times) }
    /// Turns to look the other way for a moment.
    private func glance() {
        let a = CAKeyframeAnimation(keyPath: "transform.scale.x")
        a.values = [1, -1, -1, 1]; a.keyTimes = [0, 0.08, 0.92, 1]; a.duration = 3
        sprite.add(a, forKey: "gesture")
    }

    // MARK: Particles

    private static func dot(_ size: CGFloat, star: Bool = false) -> CGImage? {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { r in
            NSColor.white.setFill()
            if star {
                let p = NSBezierPath()
                for i in 0..<8 {
                    let a = Double(i) * .pi / 4, d = i % 2 == 0 ? size / 2 : size / 7
                    let at = NSPoint(x: r.midX + cos(a) * d, y: r.midY + sin(a) * d)
                    i == 0 ? p.move(to: at) : p.line(to: at)
                }
                p.close(); p.fill()
            } else { NSBezierPath(ovalIn: r).fill() }
            return true
        }
        return DragonArt.bitmap(image)
    }

    private func cell(_ color: NSColor, star: Bool = false, up: Bool = true, speed: CGFloat, life: Float, rate: Float) -> CAEmitterCell {
        let c = CAEmitterCell()
        c.contents = Self.dot(star ? 12 : 6, star: star)
        c.color = color.cgColor
        c.birthRate = rate; c.lifetime = life; c.lifetimeRange = life * 0.3
        c.velocity = speed; c.velocityRange = speed * 0.5
        c.emissionLongitude = up ? .pi / 2 : -.pi / 2
        c.emissionRange = 0.5
        c.scale = 0.5; c.scaleRange = 0.3; c.scaleSpeed = -0.1
        c.alphaSpeed = -1 / life
        return c
    }

    private func updateEffect() {
        needsLayout = true
        guard active, !still, effect != .none else { effects.birthRate = 0; return }
        switch effect {
        case .none: break
        case .embers: effects.emitterCells = [cell(PyroTheme.ember, speed: 24, life: 2.4, rate: 3), cell(PyroTheme.gold, speed: 18, life: 2, rate: 2)]
        case .snow: effects.emitterCells = [cell(.white, up: false, speed: 22, life: 3.4, rate: 4)]
        case .stars: effects.emitterCells = [cell(PyroTheme.gold, star: true, speed: 9, life: 2.6, rate: 2)]
        }
        effects.birthRate = 1
    }

    private func burst() {
        effects.emitterCells = [cell(PyroTheme.ember, speed: 70, life: 1.3, rate: 40), cell(PyroTheme.gold, star: true, speed: 60, life: 1.4, rate: 18)]
        effects.birthRate = 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in self?.effects.birthRate = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in self?.updateEffect() }
    }
}
