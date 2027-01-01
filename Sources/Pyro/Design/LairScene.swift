import PyroCore
import SwiftUI

/// Where a dragon lives: a moon, two ranges of land and the ledge it sits on. Each dragon has its own country.
/// Always drawn as night, in light mode too, because that is when the fire looks best.
struct LairScene: View {
    let look: DragonLook
    /// How much of the height the ledge takes up.
    var ledge: CGFloat = 0.16
    var moon = UnitPoint(x: 0.72, y: 0.4)

    var body: some View {
        let c = LairColours.of(look)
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

    /// One range of whatever grows or stands in this dragon's country. Sizes follow the height, so wide windows show more land, not stretched land.
    private func land(_ s: CGSize, base: CGFloat, height: CGFloat, step: CGFloat, seed: Int) -> Path {
        let y = s.height * base, h = s.height * height, w = s.height * step * 2.4
        var p = Path(CGRect(x: 0, y: y, width: s.width, height: s.height - y))
        for i in 0...(Int(s.width / w) + 2) {
            let x = CGFloat(i) * w - w * 0.5 + Self.noise(i, seed) * w * 0.5, tall = h * (0.45 + 0.75 * Self.noise(i, seed + 1)), half = w * (0.5 + 0.35 * Self.noise(i, seed + 2))
            func tri(_ cx: CGFloat, _ half: CGFloat, _ tall: CGFloat, from foot: CGFloat = 0) {
                p.move(to: CGPoint(x: cx - half, y: y + 1 - foot)); p.addLine(to: CGPoint(x: cx, y: y - foot - tall)); p.addLine(to: CGPoint(x: cx + half, y: y + 1 - foot)); p.closeSubpath()
            }
            switch look {
            case .ember: // Volcanoes with their tops missing.
                let top = half * 0.24
                p.move(to: CGPoint(x: x - half * 1.3, y: y + 1)); p.addQuadCurve(to: CGPoint(x: x - top, y: y - tall), control: CGPoint(x: x - top * 1.9, y: y - tall * 0.35))
                p.addQuadCurve(to: CGPoint(x: x + top, y: y - tall), control: CGPoint(x: x, y: y - tall + top * 0.7))
                p.addQuadCurve(to: CGPoint(x: x + half * 1.3, y: y + 1), control: CGPoint(x: x + top * 1.9, y: y - tall * 0.35)); p.closeSubpath()
            case .moss: // Round trees.
                let r = half * 0.62
                p.addRect(CGRect(x: x - r * 0.12, y: y - tall * 0.5, width: r * 0.24, height: tall * 0.5 + 1))
                p.addEllipse(in: CGRect(x: x - r, y: y - tall * 0.5 - r * 1.2, width: 2 * r, height: 1.9 * r))
            case .frost: // Peaks.
                tri(x, half * 0.95, tall * 1.25); tri(x + half * 0.7, half * 0.55, tall * 0.7)
            case .amethyst: // Crystals leaning out of the ground.
                for (k, lean) in [(-0.3, -0.35), (0.05, 0.08), (0.36, 0.4)] as [(CGFloat, CGFloat)] {
                    let t = tall * (k == 0.05 ? 1.2 : 0.75), b = half * 0.2, foot = x + k * half
                    p.move(to: CGPoint(x: foot - b, y: y + 2)); p.addLine(to: CGPoint(x: foot - b + lean * t * 0.8, y: y - t * 0.75))
                    p.addLine(to: CGPoint(x: foot + lean * t, y: y - t)); p.addLine(to: CGPoint(x: foot + b + lean * t * 0.8, y: y - t * 0.78)); p.addLine(to: CGPoint(x: foot + b, y: y + 2)); p.closeSubpath()
                }
            case .gold: // Towers and battlements.
                let b = half * 0.42
                p.addRect(CGRect(x: x - b, y: y - tall, width: 2 * b, height: tall + 1))
                for k in 0..<3 { p.addRect(CGRect(x: x - b * 1.15 + CGFloat(k) * b * 0.9, y: y - tall - b * 0.32, width: b * 0.5, height: b * 0.34)) }
                if i % 2 == 0 { tri(x + b * 1.9, b * 0.62, b * 1.6, from: tall * 0.62); p.addRect(CGRect(x: x + b * 1.45, y: y - tall * 0.62, width: b * 0.9, height: tall * 0.62 + 1)) }
            case .shadow: // Pines.
                for k in 0..<3 { tri(x, half * (0.5 - CGFloat(k) * 0.12), tall * 0.55, from: tall * 0.33 * CGFloat(k)) }
                tri(x + half * 0.72, half * 0.26, tall * 0.75)
            }
        }
        return p
    }
}

/// Slow sparks in the dragon's colours. Drawn by the window server, so they cost the app nothing.
struct Motes: NSViewRepresentable {
    let look: DragonLook
    @Environment(\.accessibilityReduceMotion) private var still

    func makeNSView(context: Context) -> MotesView { MotesView() }
    func updateNSView(_ v: MotesView, context: Context) { v.show(still ? nil : look) }

    final class MotesView: NSView {
        private let emitter = CAEmitterLayer()
        private var look: DragonLook?
        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true; layer?.masksToBounds = true; layer?.addSublayer(emitter)
            emitter.emitterShape = .line; emitter.birthRate = 0
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        func show(_ new: DragonLook?) {
            guard new != look else { return }
            look = new; needsLayout = true
            emitter.emitterCells = new.map { [Spark.mote($0)] }
            rest()
        }
        /// Nothing drifts while nobody can see it.
        private func rest() { emitter.birthRate = look != nil && window?.occlusionState.contains(.visible) == true ? 1 : 0 }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self)
            if let window { NotificationCenter.default.addObserver(self, selector: #selector(occlusionChanged), name: NSWindow.didChangeOcclusionStateNotification, object: window) }
            rest()
        }
        @objc private func occlusionChanged() { rest() }
        override func layout() {
            super.layout()
            let falls = look?.motesFall == true
            emitter.frame = bounds
            emitter.emitterPosition = CGPoint(x: bounds.midX, y: falls ? bounds.maxY + 4 : bounds.height * 0.12)
            emitter.emitterSize = CGSize(width: bounds.width, height: 1)
        }
    }
}

extension DragonLook {
    /// Snow and leaves come down; sparks go up.
    var motesFall: Bool { self == .frost || self == .moss }
}

/// Particles shared by the scenes, the dragon and the celebrations.
enum Spark {
    enum Shape: String { case dot, star, leaf, flake, shard }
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
            case .leaf: let p = NSBezierPath(); p.move(to: NSPoint(x: 2, y: 12)); p.curve(to: NSPoint(x: 22, y: 12), controlPoint1: NSPoint(x: 8, y: 22), controlPoint2: NSPoint(x: 16, y: 20)); p.curve(to: NSPoint(x: 2, y: 12), controlPoint1: NSPoint(x: 16, y: 4), controlPoint2: NSPoint(x: 8, y: 2)); p.fill()
            case .shard: let p = NSBezierPath(); for (i, at) in [(12, 23), (17, 13), (12, 1), (7, 13)].enumerated() { let n = NSPoint(x: at.0, y: at.1); i == 0 ? p.move(to: n) : p.line(to: n) }; p.close(); p.fill()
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
        c.spin = shape == .leaf || shape == .flake ? 0.6 : 0; c.spinRange = c.spin
        return c
    }

    static func shape(_ look: DragonLook) -> Shape {
        switch look { case .ember, .shadow: return .dot; case .moss: return .leaf; case .frost: return .flake; case .amethyst: return .shard; case .gold: return .star }
    }

    static func mote(_ look: DragonLook) -> CAEmitterCell {
        let c = cell(shape(look), LairColours.of(look).flame.withAlphaComponent(look == .moss ? 0.6 : 0.8), speed: look == .ember ? 24 : 13, life: 9, rate: 3.2, up: !look.motesFall, scale: 0.2, spread: 0.9)
        c.xAcceleration = look == .moss ? 3 : 0
        return c
    }
}
