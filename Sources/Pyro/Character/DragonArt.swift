import AppKit
import PyroCore

/// The dragon's pictures. One set of drawings is repainted for each dragon: scales, wings, horns, fire and eyes
/// each get their own colour, and some dragons wear something extra. Main thread only.
enum DragonArt {
    private static var cache: [String: NSImage] = [:]

    static func load(_ name: String) -> NSImage? {
        let bundled = Bundle.main.resourceURL?.appendingPathComponent("Art/\(name).png")
        if let bundled, FileManager.default.fileExists(atPath: bundled.path) { return NSImage(contentsOf: bundled) }
        // Beside the executable under `swift run`. Bundle.module would do this too, but it writes the builder's own folder path into the app.
        guard let url = Bundle(url: Bundle.main.bundleURL.appendingPathComponent("Pyro_Pyro.bundle"))?.url(forResource: name, withExtension: "png", subdirectory: "Art") else { return nil }
        return NSImage(contentsOf: url)
    }

    static func image(_ name: String, look: DragonLook) -> NSImage? {
        let key = name + "/" + look.rawValue
        if let hit = cache[key] { return hit }
        guard let plain = load(name) else { return nil }
        let image = look == .ember ? plain : painted(plain, pose: Pose.all[name] ?? Pose(), look: look) ?? plain
        cache[key] = image
        return image
    }

    static func bitmap(_ image: NSImage?) -> CGImage? {
        guard let image else { return nil }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    // MARK: Painting

    /// Where things are in each drawing, as fractions measured from the top left.
    /// Fire and horns share a colour in the original, so they can only be told apart by position.
    struct Pose {
        var fire: [CGRect] = []
        var eyes: [CGRect] = []
        /// Nothing but fire in here, and nothing to repaint in there.
        var onlyFire = CGRect.null, keep = CGRect.null
        /// Middle of the top of the head, its width, and how far it leans, in radians.
        var head: (at: CGPoint, width: CGFloat, lean: CGFloat)?

        static let all: [String: Pose] = [
            "idle": Pose(fire: [CGRect(x: 0, y: 0.35, width: 0.235, height: 0.39)], eyes: [CGRect(x: 0.73, y: 0.19, width: 0.13, height: 0.12)], head: (CGPoint(x: 0.75, y: 0.135), 0.13, 0.3)),
            "fire": Pose(fire: [CGRect(x: 0.56, y: 0.24, width: 0.44, height: 0.56), CGRect(x: 0.02, y: 0.81, width: 0.15, height: 0.19)], onlyFire: CGRect(x: 0.67, y: 0.2, width: 0.33, height: 0.6), head: (CGPoint(x: 0.525, y: 0.25), 0.07, 0.25)),
            "flyDown": Pose(fire: [CGRect(x: 0.07, y: 0.77, width: 0.2, height: 0.23)], head: (CGPoint(x: 0.775, y: 0.2), 0.07, 0.3)),
            "flyUp": Pose(fire: [CGRect(x: 0, y: 0.85, width: 0.2, height: 0.15)], head: (CGPoint(x: 0.865, y: 0.475), 0.08, 0.3)),
            "reading": Pose(fire: [CGRect(x: 0.82, y: 0.17, width: 0.18, height: 0.42)], eyes: [CGRect(x: 0.17, y: 0.44, width: 0.24, height: 0.14)], keep: CGRect(x: 0, y: 0.58, width: 0.47, height: 0.42), head: (CGPoint(x: 0.345, y: 0.215), 0.13, 0.12)),
            "sleeping": Pose(fire: [CGRect(x: 0.31, y: 0.73, width: 0.32, height: 0.27), CGRect(x: 0.63, y: 0, width: 0.34, height: 0.31)], head: (CGPoint(x: 0.755, y: 0.43), 0.14, 0.3)),
        ]
    }

    private static func painted(_ image: NSImage, pose: Pose, look: DragonLook) -> NSImage? {
        guard let source = bitmap(image) else { return nil }
        let w = source.width, h = source.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data?.bindMemory(to: UInt8.self, capacity: w * h * 4) else { return nil }
        ctx.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
        let paint = look.paint
        for y in 0..<h {
            for x in 0..<w {
                let i = (y * w + x) * 4
                let a = Double(data[i + 3]) / 255
                guard a > 0.004 else { continue }
                let r = min(1, Double(data[i]) / 255 / a), g = min(1, Double(data[i + 1]) / 255 / a), b = min(1, Double(data[i + 2]) / 255 / a)
                let at = CGPoint(x: (Double(x) + 0.5) / Double(w), y: (Double(y) + 0.5) / Double(h))
                if pose.keep.contains(at) { let hue = NSColor(srgbRed: r, green: g, blue: b, alpha: 1).hueComponent; if hue > 0.09, hue < 0.9 { continue } }
                let part = paint.part(r, g, b, inFire: pose.fire.contains { $0.contains(at) }, inEye: pose.eyes.contains { $0.contains(at) }, onlyFire: pose.onlyFire.contains(at))
                data[i] = UInt8(max(0, min(1, part.0)) * a * 255); data[i + 1] = UInt8(max(0, min(1, part.1)) * a * 255); data[i + 2] = UInt8(max(0, min(1, part.2)) * a * 255)
            }
        }
        // Draw the extras with the origin at the top left, like the positions above.
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: 1, y: -1)
        if let head = pose.head {
            ctx.translateBy(x: head.at.x * CGFloat(w), y: head.at.y * CGFloat(h)); ctx.rotate(by: head.lean)
            Finery.draw(look, in: ctx, size: head.width * CGFloat(w))
        }
        return ctx.makeImage().map { NSImage(cgImage: $0, size: image.size) }
    }
}

/// What each dragon wears on its head. Drawn around (0, 0), which sits on the crown of the head, with up as negative y.
private enum Finery {
    static func draw(_ look: DragonLook, in c: CGContext, size s: CGFloat) {
        switch look {
        case .gold: crown(c, s)
        case .moss: sprout(c, s * 0.95)
        case .amethyst: crystals(c, s)
        case .frost: icicles(c, s)
        case .ember, .shadow: break
        }
    }

    private static func fill(_ c: CGContext, _ path: CGPath, _ hex: Int, outline: Int? = nil, width: CGFloat = 1) {
        c.addPath(path); c.setFillColor(NSColor(hex: hex).cgColor); c.fillPath()
        if let outline { c.addPath(path); c.setStrokeColor(NSColor(hex: outline).cgColor); c.setLineWidth(width); c.setLineJoin(.round); c.strokePath() }
    }
    private static func shape(_ points: [(CGFloat, CGFloat)], _ s: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: points.map { CGPoint(x: $0.0 * s, y: $0.1 * s) }); p.closeSubpath()
        return p
    }

    private static func crown(_ c: CGContext, _ s: CGFloat) {
        let line = max(1, s * 0.05)
        fill(c, shape([(-0.5, 0.05), (-0.6, -0.55), (-0.27, -0.25), (0, -0.72), (0.27, -0.25), (0.6, -0.55), (0.5, 0.05)], s), 0xFFE89A, outline: 0x6B4A08, width: line)
        fill(c, shape([(-0.5, 0.05), (-0.52, -0.12), (0.52, -0.12), (0.5, 0.05)], s), 0xE0A51E, outline: 0x6B4A08, width: line)
        for (x, y, hex) in [(0.0, -0.72, 0x6A7BFF), (-0.6, -0.55, 0xFF5D73), (0.6, -0.55, 0xFF5D73)] as [(CGFloat, CGFloat, Int)] {
            fill(c, CGPath(ellipseIn: CGRect(x: (x - 0.1) * s, y: (y - 0.1) * s, width: 0.2 * s, height: 0.2 * s), transform: nil), hex, outline: 0x6B4A08, width: line * 0.7)
        }
    }

    private static func sprout(_ c: CGContext, _ s: CGFloat) {
        let stem = CGMutablePath(); stem.move(to: CGPoint(x: 0, y: 0.1 * s)); stem.addQuadCurve(to: CGPoint(x: 0.06 * s, y: -0.55 * s), control: CGPoint(x: -0.1 * s, y: -0.25 * s))
        c.addPath(stem); c.setStrokeColor(NSColor(hex: 0x3E5B18).cgColor); c.setLineWidth(max(1.5, s * 0.09)); c.setLineCap(.round); c.strokePath()
        for side in [-1.0, 1.0] as [CGFloat] {
            let leaf = CGMutablePath(); leaf.move(to: CGPoint(x: 0.05 * s, y: -0.5 * s))
            leaf.addQuadCurve(to: CGPoint(x: side * 0.62 * s, y: -0.86 * s), control: CGPoint(x: side * 0.16 * s, y: -0.98 * s))
            leaf.addQuadCurve(to: CGPoint(x: 0.05 * s, y: -0.5 * s), control: CGPoint(x: side * 0.52 * s, y: -0.44 * s))
            fill(c, leaf, side < 0 ? 0xC8EE6B : 0xA5D64B, outline: 0x3E5B18, width: max(1, s * 0.05))
        }
    }

    private static func crystals(_ c: CGContext, _ s: CGFloat) {
        for (x, h, lean) in [(-0.3, 0.55, -0.35), (0.3, 0.5, 0.4), (0.0, 0.85, 0.02)] as [(CGFloat, CGFloat, CGFloat)] {
            c.saveGState(); c.translateBy(x: x * s, y: 0.06 * s); c.rotate(by: lean)
            fill(c, shape([(-0.13, 0), (-0.15, -h * 0.66), (0, -h), (0.15, -h * 0.66), (0.13, 0)], s), 0xD98BFF, outline: 0x4B1763, width: max(1, s * 0.045))
            fill(c, shape([(-0.13, 0), (-0.15, -h * 0.66), (0, -h), (-0.01, -h * 0.6), (-0.01, 0)], s), 0xF7D9FF)
            c.restoreGState()
        }
    }

    private static func icicles(_ c: CGContext, _ s: CGFloat) {
        for (x, h, lean) in [(-0.34, 0.5, -0.5), (-0.12, 0.72, -0.18), (0.13, 0.66, 0.15), (0.36, 0.44, 0.5)] as [(CGFloat, CGFloat, CGFloat)] {
            c.saveGState(); c.translateBy(x: x * s, y: 0.08 * s); c.rotate(by: lean)
            fill(c, shape([(-0.11, 0), (0, -h), (0.11, 0)], s), 0xE9F8FF, outline: 0x3F6E9E, width: max(1, s * 0.045))
            fill(c, shape([(0.01, 0), (0, -h), (0.11, 0)], s), 0x9FD4F7)
            c.restoreGState()
        }
    }
}

/// How one dragon's parts are repainted.
struct DragonPaint {
    /// Hue in degrees, then how much of the original strength and lightness to keep. `lift` pulls shadows up towards white.
    struct Coat { var hue: Double; var strength = 1.0; var light = 1.0; var lift = 0.0 }
    let scales, wings, horns, fire, eyes: Coat

    func part(_ r: Double, _ g: Double, _ b: Double, inFire: Bool, inEye: Bool, onlyFire: Bool) -> (Double, Double, Double) {
        let top = max(r, g, b), low = min(r, g, b), d = top - low
        guard d > 0.02, top > 0.05 else { return (r, g, b) }
        var hue = top == r ? 60 * (g - b) / d : top == g ? 60 * (2 + (b - r) / d) : 60 * (4 + (r - g) / d)
        if hue > 300 { hue -= 360 }
        let s = d / top
        if onlyFire || (inFire && hue > 12 && hue < 75) { return Self.mix(hue, 36, s, top, fire, spread: 0.7) }
        if inEye, hue > 180, hue < 270 { return Self.mix(hue, 220, s, top, eyes, spread: 0.3) }
        if hue >= 150, hue < 262 { return Self.mix(hue, 190, s, top, wings, spread: 0.6) }
        guard hue > -60, hue < 75 else { return (r, g, b) }
        // Scales fade into horn over a narrow band, so there is no hard seam.
        let t = max(0, min(1, (hue - 17) / 9))
        let a = Self.mix(hue, 6, s, top, scales, spread: 0.5), h = Self.mix(hue, 36, s, top, horns, spread: 0.5)
        return (a.0 + (h.0 - a.0) * t, a.1 + (h.1 - a.1) * t, a.2 + (h.2 - a.2) * t)
    }

    private static func mix(_ hue: Double, _ middle: Double, _ s: Double, _ v: Double, _ c: Coat, spread: Double) -> (Double, Double, Double) {
        let h = (c.hue + (hue - middle) * spread + 720).truncatingRemainder(dividingBy: 360) / 60
        let s = min(1, s * c.strength), v = min(1, (v + (1 - v) * c.lift * v) * c.light)
        let i = floor(h), f = h - i, p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f))
        switch Int(i) { case 0: return (v, t, p); case 1: return (q, v, p); case 2: return (p, v, t); case 3: return (p, q, v); case 4: return (t, p, v); default: return (v, p, q) }
    }
}

extension DragonLook {
    var paint: DragonPaint {
        switch self {
        case .ember: return .init(scales: .init(hue: 6), wings: .init(hue: 190), horns: .init(hue: 36), fire: .init(hue: 36), eyes: .init(hue: 220))
        case .moss: return .init(scales: .init(hue: 98, strength: 0.72, light: 0.86), wings: .init(hue: 288, strength: 0.6, light: 1.1), horns: .init(hue: 62, strength: 0.6, light: 1.02), fire: .init(hue: 74, strength: 0.85), eyes: .init(hue: 30, light: 1.5))
        case .frost: return .init(scales: .init(hue: 204, strength: 0.42, light: 1.08, lift: 0.75), wings: .init(hue: 226, strength: 0.85, light: 1.35), horns: .init(hue: 210, strength: 0.25, light: 1.1, lift: 0.5), fire: .init(hue: 200, strength: 0.75), eyes: .init(hue: 190, light: 1.7))
        case .amethyst: return .init(scales: .init(hue: 278, strength: 0.72, light: 0.98), wings: .init(hue: 156, strength: 0.8, light: 1.1), horns: .init(hue: 320, strength: 0.35, light: 1.08), fire: .init(hue: 300, strength: 0.6), eyes: .init(hue: 150, light: 1.4))
        case .gold: return .init(scales: .init(hue: 43, strength: 0.92, light: 1.1, lift: 0.35), wings: .init(hue: 236, strength: 0.72, light: 1.35), horns: .init(hue: 42, strength: 0.25, light: 1.12), fire: .init(hue: 48), eyes: .init(hue: 236, light: 1.2))
        case .shadow: return .init(scales: .init(hue: 265, strength: 0.28, light: 0.46), wings: .init(hue: 348, strength: 1, light: 1.15), horns: .init(hue: 345, strength: 0.3, light: 0.62), fire: .init(hue: 160, strength: 0.5), eyes: .init(hue: 160, strength: 0.9, light: 3))
        }
    }
}
