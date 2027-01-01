import PyroCore
import SwiftUI

/// Where Pyro lives: a moon, two ranges of volcanoes and the ledge he sits on.
/// Always drawn as night, in light mode too, because that is when the fire looks best.
struct LairScene: View {
    /// How much of the height the ledge takes up.
    var ledge: CGFloat = 0.16
    var moon = UnitPoint(x: 0.72, y: 0.4)

    var body: some View {
        let c = LairColours.pyro
        Canvas { g, size in
            let sky = c.ground, far = c.ground.mixed(0.45, with: c.lift), near = c.lift.mixed(0.1, with: c.soft), floor = c.deep
            g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(nsColor: sky)))
            let r = size.height * 0.36, m = CGPoint(x: size.width * moon.x, y: size.height * moon.y)
            g.fill(Path(ellipseIn: CGRect(x: m.x - r, y: m.y - r, width: 2 * r, height: 2 * r)), with: .color(Color(nsColor: c.lift.mixed(0.2, with: c.text))))
            for i in 0..<16 {
                let x = Self.noise(i, 1) * size.width, y = Self.noise(i, 2) * size.height * 0.5, s = 1 + Self.noise(i, 3) * 1.6
                g.fill(Path(ellipseIn: CGRect(x: x, y: y, width: s, height: s)), with: .color(Color(nsColor: c.soft).opacity(0.55)))
            }
            g.fill(land(size, base: 0.5, height: 0.34, step: 0.19, seed: 10), with: .color(Color(nsColor: far)))
            g.fill(land(size, base: 0.72, height: 0.26, step: 0.13, seed: 40), with: .color(Color(nsColor: near)))
            g.fill(floorPath(size), with: .color(Color(nsColor: floor)))
        }
        .accessibilityHidden(true)
    }

    private static func noise(_ i: Int, _ salt: Int) -> CGFloat {
        let v = sin(Double(i * 127 + salt * 311) * 12.9898) * 43758.5453
        return CGFloat(v - floor(v))
    }

    private func floorPath(_ s: CGSize) -> Path {
        let y = s.height * (1 - ledge)
        return Path { p in
            p.move(to: CGPoint(x: 0, y: y + 7))
            p.addCurve(to: CGPoint(x: s.width, y: y + 5), control1: CGPoint(x: s.width * 0.3, y: y - 9), control2: CGPoint(x: s.width * 0.62, y: y + 8))
            p.addLine(to: CGPoint(x: s.width, y: s.height)); p.addLine(to: CGPoint(x: 0, y: s.height)); p.closeSubpath()
        }
    }

    /// One range of volcanoes with their tops missing. Sizes follow the height, so wide windows show more land, not stretched land.
    private func land(_ s: CGSize, base: CGFloat, height: CGFloat, step: CGFloat, seed: Int) -> Path {
        let y = s.height * base, h = s.height * height, w = s.height * step * 2.4
        var p = Path(CGRect(x: 0, y: y, width: s.width, height: s.height - y))
        for i in 0...(Int(s.width / w) + 2) {
            let x = CGFloat(i) * w - w * 0.5 + Self.noise(i, seed) * w * 0.5, tall = h * (0.45 + 0.75 * Self.noise(i, seed + 1)), half = w * (0.5 + 0.35 * Self.noise(i, seed + 2))
            let top = half * 0.24
            p.move(to: CGPoint(x: x - half * 1.3, y: y + 1)); p.addQuadCurve(to: CGPoint(x: x - top, y: y - tall), control: CGPoint(x: x - top * 1.9, y: y - tall * 0.35))
            p.addQuadCurve(to: CGPoint(x: x + top, y: y - tall), control: CGPoint(x: x, y: y - tall + top * 0.7))
            p.addQuadCurve(to: CGPoint(x: x + half * 1.3, y: y + 1), control: CGPoint(x: x + top * 1.9, y: y - tall * 0.35)); p.closeSubpath()
        }
        return p
    }
}

/// Slow sparks from Pyro's fire. Drawn by the window server, so they cost the app nothing.
struct Motes: NSViewRepresentable {
    @Environment(\.accessibilityReduceMotion) private var still

    func makeNSView(context: Context) -> MotesView { MotesView() }
    func updateNSView(_ v: MotesView, context: Context) { v.show(!still) }

    final class MotesView: NSView {
        private let emitter = CAEmitterLayer()
        private var on = false
        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true; layer?.masksToBounds = true; layer?.addSublayer(emitter)
            emitter.emitterShape = .line; emitter.birthRate = 0
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        func show(_ value: Bool) {
            guard value != on else { return }
            on = value
            emitter.emitterCells = on ? [Spark.cell(.dot, LairColours.pyro.flame.withAlphaComponent(0.8), speed: 24, life: 9, rate: 3.2, scale: 0.2, spread: 0.9)] : []
            rest()
        }
        /// Nothing drifts while nobody can see it.
        private func rest() { emitter.birthRate = on && window?.occlusionState.contains(.visible) == true ? 1 : 0 }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self)
            if let window { NotificationCenter.default.addObserver(self, selector: #selector(occlusionChanged), name: NSWindow.didChangeOcclusionStateNotification, object: window) }
            rest()
        }
        @objc private func occlusionChanged() { rest() }
        override func layout() {
            super.layout()
            emitter.frame = bounds
            emitter.emitterPosition = CGPoint(x: bounds.midX, y: bounds.height * 0.12)
            emitter.emitterSize = CGSize(width: bounds.width, height: 1)
        }
    }
}

/// Particles shared by the scenes, the dragon and the celebrations.
enum Spark {
    enum Shape: String { case dot, star, flake }
    private static var cache: [Shape: CGImage] = [:]

    static func image(_ shape: Shape) -> CGImage? {
        if let hit = cache[shape] { return hit }
        let s: CGFloat = 24
        let image = NSImage(size: NSSize(width: s, height: s), flipped: false) { r in
            NSColor.white.set()
            let m = NSPoint(x: r.midX, y: r.midY)
            func star(_ points: Int, _ inner: CGFloat) {
                let p = NSBezierPath()
                for i in 0..<points * 2 {
                    let a = CGFloat(i) * .pi / CGFloat(points), d: CGFloat = i % 2 == 0 ? s / 2 : s * inner
                    let at = NSPoint(x: m.x + CoreGraphics.cos(a) * d, y: m.y + CoreGraphics.sin(a) * d); i == 0 ? p.move(to: at) : p.line(to: at)
                }
                p.close(); p.fill()
            }
            switch shape {
            case .dot: NSBezierPath(ovalIn: r.insetBy(dx: 5, dy: 5)).fill()
            case .star: star(4, 0.14)
            case .flake: star(6, 0.1)
            }
            return true
        }
        cache[shape] = DragonArt.bitmap(image)
        return cache[shape]
    }

    static func cell(_ shape: Shape, _ color: NSColor, speed: CGFloat, life: Float, rate: Float, up: Bool = true, scale: CGFloat = 0.25, spread: CGFloat = 0.5) -> CAEmitterCell {
        let c = CAEmitterCell()
        c.contents = image(shape); c.color = color.cgColor
        c.birthRate = rate; c.lifetime = life; c.lifetimeRange = life * 0.3
        c.velocity = speed; c.velocityRange = speed * 0.5
        c.emissionLongitude = up ? .pi / 2 : -.pi / 2; c.emissionRange = spread
        c.scale = scale; c.scaleRange = scale * 0.5; c.scaleSpeed = -0.02
        c.alphaSpeed = -1 / life
        c.spin = shape == .flake ? 0.6 : 0; c.spinRange = c.spin
        return c
    }
}
