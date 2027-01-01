import AppKit
import PyroCore

/// Where things go on one drawing of Pyro. Points are fractions of the picture, measured from its top left.
/// Lengths are fractions of its width.
struct Pose {
    /// The crown of the head, how wide a hat should be there, and how far the head leans, in radians.
    var head: (at: CGPoint, width: CGFloat, lean: CGFloat)
    /// The visible eyes, the size of a lens, and where the arm of the glasses disappears behind the cheek.
    var eyes: [CGPoint], lens: CGFloat, ear: CGPoint
    /// A line around the visible side of the neck, from the back to the front, and how thick a scarf is there.
    var neck: (from: CGPoint, bend: CGPoint, to: CGPoint), thickness: CGFloat
    /// How far along that line the front of the neck is, and which way is down for things that hang from it.
    var front: CGFloat = 0.72, hang: CGFloat = 0
    /// Parts of Pyro that are in front of his neck.
    var inFront: [CGPoint] = []

    private static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    static let all: [String: Pose] = [
        "idle": Pose(head: (p(0.745, 0.13), 0.15, 0.24), eyes: [p(0.805, 0.232)], lens: 0.066, ear: p(0.64, 0.285),
                     neck: (p(0.65, 0.49), p(0.74, 0.61), p(0.825, 0.49)), thickness: 0.062),
        "reading": Pose(head: (p(0.335, 0.245), 0.15, 0.12), eyes: [p(0.207, 0.5), p(0.332, 0.53)], lens: 0.055, ear: p(0.455, 0.5),
                        neck: (p(0.5, 0.545), p(0.49, 0.69), p(0.405, 0.715)), thickness: 0.055, front: 0.5,
                        inFront: [p(0.1, 0.4), p(0.4, 0.4), p(0.47, 0.57), p(0.425, 0.62), p(0.42, 0.68), p(0.43, 0.98), p(0, 0.98), p(0, 0.55)]),
        "sleeping": Pose(head: (p(0.735, 0.475), 0.15, 0.2), eyes: [p(0.755, 0.7), p(0.893, 0.735)], lens: 0.06, ear: p(0.615, 0.62),
                         neck: (p(0.6, 0.5), p(0.475, 0.66), p(0.6, 0.81)), thickness: 0.055, front: 0.72,
                         inFront: [p(0.645, 0.5), p(0.53, 0.57), p(0.6, 0.62), p(0.52, 0.7), p(0.61, 0.72), p(0.58, 0.77), p(0.66, 0.79), p(0.8, 0.7)]),
        "fire": Pose(head: (p(0.507, 0.25), 0.066, 0.12), eyes: [p(0.568, 0.275)], lens: 0.026, ear: p(0.505, 0.3),
                     neck: (p(0.452, 0.34), p(0.5, 0.37), p(0.485, 0.44)), thickness: 0.03, front: 0.75),
        "flyUp": Pose(head: (p(0.855, 0.475), 0.085, 0.3), eyes: [p(0.888, 0.524)], lens: 0.03, ear: p(0.815, 0.545),
                      neck: (p(0.755, 0.512), p(0.81, 0.535), p(0.79, 0.59)), thickness: 0.036, front: 0.75),
        "flyDown": Pose(head: (p(0.77, 0.2), 0.07, 0.3), eyes: [p(0.792, 0.3)], lens: 0.026, ear: p(0.73, 0.32),
                        neck: (p(0.675, 0.24), p(0.722, 0.28), p(0.705, 0.37)), thickness: 0.03, front: 0.75),
    ]

    /// Nobody in particular, for drawing an accessory by itself. Glasses get two lenses and neckwear makes a full loop.
    static let stand = Pose(head: (p(0.5, 0.79), 0.46, 0), eyes: [p(0.28, 0.5), p(0.72, 0.5)], lens: 0.19, ear: p(0.96, 0.44),
                            neck: (p(0.14, 0.2), p(0.5, 0.78), p(0.86, 0.2)), thickness: 0.15, front: 0.5)
}

/// Draws accessories straight onto a picture of Pyro. The context is in pixels with the origin at the picture's top left.
struct Finery {
    let c: CGContext
    let pose: Pose
    let size: CGSize

    func draw(_ item: Accessory) {
        c.saveGState(); defer { c.restoreGState() }
        c.setLineJoin(.round); c.setLineCap(.round)
        switch item {
        case .scarf: scarf()
        case .bowTie: bowTie()
        case .amulet: amulet()
        case .glasses: glasses(dark: false)
        case .sunglasses: glasses(dark: true)
        case .sprout, .wizardHat, .crown:
            let s = pose.head.width * size.width, at = place(pose.head.at)
            c.translateBy(x: at.x, y: at.y); c.rotate(by: pose.head.lean)
            switch item { case .crown: crown(s); case .wizardHat: wizardHat(s); default: sprout(s) }
        }
    }

    // MARK: Helpers

    private func place(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * size.width, y: p.y * size.height) }
    private func cg(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor { NSColor(hex: hex).withAlphaComponent(alpha).cgColor }
    private func fill(_ path: CGPath, _ hex: Int, _ alpha: CGFloat = 1, outline: Int? = nil, width: CGFloat = 1) {
        c.addPath(path); c.setFillColor(cg(hex, alpha)); c.fillPath()
        if let outline { stroke(path, outline, width) }
    }
    private func stroke(_ path: CGPath, _ hex: Int, _ width: CGFloat, _ alpha: CGFloat = 1) {
        c.addPath(path); c.setStrokeColor(cg(hex, alpha)); c.setLineWidth(width); c.strokePath()
    }
    private func shape(_ points: [(CGFloat, CGFloat)], _ s: CGFloat) -> CGPath {
        let p = CGMutablePath(); p.addLines(between: points.map { CGPoint(x: $0.0 * s, y: $0.1 * s) }); p.closeSubpath(); return p
    }
    private func disc(_ at: CGPoint, _ r: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r), transform: nil) }
    private func star(_ at: CGPoint, _ r: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: (0..<10).map { i in
            let a = CGFloat(i) * .pi / 5 - .pi / 2, d = i % 2 == 0 ? r : r * 0.45
            return CGPoint(x: at.x + cos(a) * d, y: at.y + sin(a) * d)
        }); p.closeSubpath(); return p
    }

    // MARK: Hats. Drawn around (0, 0) on the crown of the head, with up as negative y.

    private func crown(_ s: CGFloat) {
        let line = max(1, s * 0.05), edge = 0x6B4A08
        fill(shape([(-0.5, 0.05), (-0.6, -0.55), (-0.27, -0.25), (0, -0.72), (0.27, -0.25), (0.6, -0.55), (0.5, 0.05)], s), 0xFFD65C, outline: edge, width: line)
        fill(shape([(-0.44, -0.1), (-0.52, -0.38), (-0.27, -0.16), (-0.03, -0.55), (-0.1, -0.1)], s), 0xFFF0B0)
        fill(shape([(-0.5, 0.07), (-0.52, -0.12), (0.52, -0.12), (0.5, 0.07)], s), 0xE0A51E, outline: edge, width: line)
        for (x, y, hex) in [(0, -0.72, 0x6A7BFF), (-0.6, -0.55, 0xFF5D73), (0.6, -0.55, 0xFF5D73)] as [(CGFloat, CGFloat, Int)] {
            fill(disc(CGPoint(x: x * s, y: y * s), 0.1 * s), hex, outline: edge, width: line * 0.7)
        }
        for x in [-0.3, 0, 0.3] as [CGFloat] { fill(disc(CGPoint(x: x * s, y: -0.025 * s), 0.045 * s), 0x3FC8B4) }
    }

    private func sprout(_ s: CGFloat) {
        let stem = CGMutablePath(); stem.move(to: CGPoint(x: 0, y: 0.1 * s)); stem.addQuadCurve(to: CGPoint(x: 0.06 * s, y: -0.55 * s), control: CGPoint(x: -0.1 * s, y: -0.25 * s))
        stroke(stem, 0x2F4A12, max(2, s * 0.13)); stroke(stem, 0x7DAE34, max(1, s * 0.06))
        for side in [-1.0, 1.0] as [CGFloat] {
            let leaf = CGMutablePath(); leaf.move(to: CGPoint(x: 0.05 * s, y: -0.5 * s))
            leaf.addQuadCurve(to: CGPoint(x: side * 0.68 * s, y: -0.88 * s), control: CGPoint(x: side * 0.16 * s, y: -1.04 * s))
            leaf.addQuadCurve(to: CGPoint(x: 0.05 * s, y: -0.5 * s), control: CGPoint(x: side * 0.58 * s, y: -0.4 * s))
            fill(leaf, side < 0 ? 0xC8EE6B : 0xA5D64B, outline: 0x2F4A12, width: max(1, s * 0.05))
            let vein = CGMutablePath(); vein.move(to: CGPoint(x: 0.07 * s, y: -0.53 * s)); vein.addQuadCurve(to: CGPoint(x: side * 0.5 * s, y: -0.8 * s), control: CGPoint(x: side * 0.25 * s, y: -0.72 * s))
            stroke(vein, 0x5E8A22, max(0.8, s * 0.03))
        }
    }

    private func wizardHat(_ s: CGFloat) {
        let line = max(1, s * 0.045), edge = 0x191A45
        fill(CGPath(ellipseIn: CGRect(x: -0.95 * s, y: -0.2 * s, width: 1.9 * s, height: 0.42 * s), transform: nil), 0x3F44A8, outline: edge, width: line)
        func cone(_ inset: CGFloat) -> CGPath {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: (-0.56 + inset) * s, y: -0.02 * s))
            p.addQuadCurve(to: CGPoint(x: -0.3 * s, y: -1.18 * s), control: CGPoint(x: (-0.28 + inset) * s, y: -0.62 * s))
            p.addQuadCurve(to: CGPoint(x: -0.62 * s, y: -1.5 * s), control: CGPoint(x: -0.36 * s, y: -1.42 * s))
            p.addQuadCurve(to: CGPoint(x: 0.1 * s, y: -1.15 * s), control: CGPoint(x: -0.08 * s, y: -1.56 * s))
            p.addQuadCurve(to: CGPoint(x: 0.56 * s, y: -0.02 * s), control: CGPoint(x: 0.34 * s, y: -0.62 * s))
            p.addQuadCurve(to: CGPoint(x: (-0.56 + inset) * s, y: -0.02 * s), control: CGPoint(x: 0, y: 0.16 * s))
            p.closeSubpath(); return p
        }
        fill(cone(0), 0x5960D6)
        c.saveGState(); c.addPath(cone(0)); c.clip()
        // Lit from the front, with a gold band at the brim.
        fill(shape([(-0.9, 0.2), (-0.6, -1.7), (-0.18, -1.3), (-0.2, 0.2)], s), 0x3F44A8)
        let band = CGMutablePath(); band.move(to: CGPoint(x: -0.7 * s, y: -0.13 * s)); band.addQuadCurve(to: CGPoint(x: 0.7 * s, y: -0.13 * s), control: CGPoint(x: 0, y: 0.06 * s))
        c.setLineCap(.butt); stroke(band, 0x8A5A0A, 0.22 * s); stroke(band, 0xFFC94A, 0.15 * s); c.setLineCap(.round)
        c.restoreGState()
        stroke(cone(0), edge, line)
        fill(star(CGPoint(x: 0.1 * s, y: -0.5 * s), 0.16 * s), 0xFFE08A)
        fill(star(CGPoint(x: -0.13 * s, y: -0.95 * s), 0.1 * s), 0xFFE08A)
        fill(star(CGPoint(x: -0.24 * s, y: -0.42 * s), 0.07 * s), 0xFFE08A)
    }

    // MARK: Glasses

    private func glasses(dark: Bool) {
        let r = pose.lens * size.width, eyes = pose.eyes.map(place), ear = place(pose.ear), line = max(1.4, r * 0.2)
        let edge = dark ? 0x0B0B12 : 0x3A2410, metal = dark ? 0x565A78 : 0xF2B742
        let wires = CGMutablePath()
        if let last = eyes.last, let first = eyes.first {
            // The arm runs towards whichever side the ear is on, from the lens nearest to it.
            let near = abs(ear.x - first.x) < abs(ear.x - last.x) ? first : last, dir: CGFloat = ear.x < near.x ? -1 : 1
            wires.move(to: CGPoint(x: near.x + dir * r * 0.95, y: near.y - r * 0.1)); wires.addLine(to: ear)
            if eyes.count == 2 {
                let d = CGVector(dx: last.x - first.x, dy: last.y - first.y), n = max(1, hypot(d.dx, d.dy)), k = r / n
                wires.move(to: CGPoint(x: first.x + d.dx * k, y: first.y + d.dy * k - r * 0.15))
                wires.addQuadCurve(to: CGPoint(x: last.x - d.dx * k, y: last.y - d.dy * k - r * 0.15), control: CGPoint(x: (first.x + last.x) / 2, y: (first.y + last.y) / 2 - r * 0.5))
            } else {
                // Seen from the side, the bridge reaches over the nose.
                wires.move(to: CGPoint(x: near.x - dir * r * 0.95, y: near.y - r * 0.1))
                wires.addQuadCurve(to: CGPoint(x: near.x - dir * r * 1.5, y: near.y + r * 0.12), control: CGPoint(x: near.x - dir * r * 1.3, y: near.y - r * 0.3))
            }
        }
        stroke(wires, edge, line * 1.9); stroke(wires, metal, line)
        for e in eyes {
            let lens: CGPath
            if dark {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: e.x - r * 1.12, y: e.y - r * 0.72)); p.addLine(to: CGPoint(x: e.x + r * 1.12, y: e.y - r * 0.72))
                p.addCurve(to: CGPoint(x: e.x, y: e.y + r * 0.98), control1: CGPoint(x: e.x + r * 1.25, y: e.y + r * 0.45), control2: CGPoint(x: e.x + r * 0.72, y: e.y + r * 0.98))
                p.addCurve(to: CGPoint(x: e.x - r * 1.12, y: e.y - r * 0.72), control1: CGPoint(x: e.x - r * 0.72, y: e.y + r * 0.98), control2: CGPoint(x: e.x - r * 1.25, y: e.y + r * 0.45))
                p.closeSubpath(); lens = p
            } else { lens = disc(e, r) }
            fill(lens, dark ? 0x1B1D2C : 0xDDF3FF, dark ? 0.96 : 0.2)
            c.saveGState(); c.addPath(lens); c.clip()
            if dark { fill(shape([(-2, 0.1), (2, -0.5), (2, 2), (-2, 2)], r).moved(e), 0x35507A, 0.55) }
            fill(shape([(-0.75, 1.1), (0.05, -1.1), (0.4, -1.1), (-0.4, 1.1)], r).moved(e), 0xFFFFFF, dark ? 0.3 : 0.34)
            c.restoreGState()
            stroke(lens, edge, line * 1.9); stroke(lens, metal, line)
        }
    }

    // MARK: Around the neck

    private var loop: (path: CGPath, front: CGPoint, width: CGFloat) {
        let a = place(pose.neck.from), b = place(pose.neck.bend), d = place(pose.neck.to), t = pose.front
        let path = CGMutablePath(); path.move(to: a); path.addQuadCurve(to: d, control: b)
        let front = CGPoint(x: (1 - t) * (1 - t) * a.x + 2 * t * (1 - t) * b.x + t * t * d.x, y: (1 - t) * (1 - t) * a.y + 2 * t * (1 - t) * b.y + t * t * d.y)
        return (path, front, pose.thickness * size.width)
    }

    private func scarf() {
        let (path, front, w) = loop, edge = 0x0C3A3C, line = max(1, w * 0.1)
        c.saveGState()
        c.translateBy(x: front.x, y: front.y); c.rotate(by: pose.hang)
        // The two ends, with a fringe.
        for (lean, long, hex) in [(0.32, 1.75, 0x1F7C7C), (-0.1, 2.25, 0x2FA39B)] as [(CGFloat, CGFloat, Int)] {
            c.saveGState(); c.rotate(by: lean)
            for x in [-0.36, -0.12, 0.12, 0.36] as [CGFloat] {
                let f = CGMutablePath(); f.move(to: CGPoint(x: x * w, y: long * w)); f.addLine(to: CGPoint(x: x * w * 1.08, y: (long + 0.34) * w))
                stroke(f, edge, line * 2.2); stroke(f, 0xFFE6B3, line * 1.1)
            }
            let end = shape([(-0.36, 0), (0.36, 0), (0.48, long), (-0.48, long)], w)
            fill(end, hex, outline: edge, width: line)
            fill(shape([(-0.455, long - 0.52), (0.455, long - 0.52), (0.47, long - 0.26), (-0.47, long - 0.26)], w), 0xFFE6B3)
            c.restoreGState()
        }
        c.restoreGState()
        stroke(path, edge, w + 2 * line); stroke(path, 0x2FA39B, w)
        // Ribs of wool around the loop.
        c.saveGState(); c.setLineCap(.butt); c.setLineDash(phase: 0, lengths: [w * 0.16, w * 0.5]); stroke(path, 0xFFE6B3, w * 0.98); c.restoreGState()
        let knot = CGPath(roundedRect: CGRect(x: -0.52 * w, y: -0.5 * w, width: 1.04 * w, height: 1.05 * w), cornerWidth: 0.34 * w, cornerHeight: 0.34 * w, transform: nil)
        fill(knot.moved(front), 0x38B5AB, outline: edge, width: line)
    }

    private func bowTie() {
        let (path, front, w) = loop, edge = 0x10163F, line = max(1, w * 0.1)
        stroke(path, edge, w * 0.5 + 2 * line); stroke(path, 0x2C3C9C, w * 0.5)
        for side in [-1.0, 1.0] as [CGFloat] {
            let wing = CGMutablePath(); wing.move(to: .zero)
            wing.addCurve(to: CGPoint(x: side * 1.7 * w, y: -0.85 * w), control1: CGPoint(x: side * 0.5 * w, y: -0.5 * w), control2: CGPoint(x: side * 1.1 * w, y: -1.0 * w))
            wing.addQuadCurve(to: CGPoint(x: side * 1.7 * w, y: 0.85 * w), control: CGPoint(x: side * 1.45 * w, y: 0))
            wing.addCurve(to: .zero, control1: CGPoint(x: side * 1.1 * w, y: 1.0 * w), control2: CGPoint(x: side * 0.5 * w, y: 0.5 * w))
            wing.closeSubpath()
            fill(wing.moved(front), side < 0 ? 0x4A60D8 : 0x3B4FC0, outline: edge, width: line)
            for (x, y) in [(0.75, -0.2), (1.2, 0.3), (1.28, -0.42), (0.85, 0.34)] as [(CGFloat, CGFloat)] { fill(disc(CGPoint(x: front.x + side * x * w, y: front.y + y * w), 0.11 * w), 0xFFFFFF, 0.9) }
        }
        fill(CGPath(roundedRect: CGRect(x: -0.34 * w, y: -0.42 * w, width: 0.68 * w, height: 0.84 * w), cornerWidth: 0.2 * w, cornerHeight: 0.2 * w, transform: nil).moved(front), 0x5B72EE, outline: edge, width: line)
    }

    private func amulet() {
        let (path, front, w) = loop, edge = 0x2B3145, line = max(1, w * 0.1)
        stroke(path, edge, w * 0.34); stroke(path, 0xC9D3E6, w * 0.17)
        c.saveGState(); c.setLineDash(phase: 0, lengths: [w * 0.05, w * 0.36]); stroke(path, 0xF6F9FF, w * 0.3); c.restoreGState()
        let at = CGPoint(x: front.x + sin(-pose.hang) * w, y: front.y + cos(pose.hang) * w), r = 0.92 * w
        for (k, alpha) in [(1.75, 0.1), (1.4, 0.18)] as [(CGFloat, CGFloat)] { fill(disc(at, r * k), 0xBFE6FF, alpha) }
        fill(disc(at, r), 0xD3DCEB, outline: edge, width: line)
        fill(disc(at, r * 0.76), 0x6FB5EE, outline: edge, width: line * 0.7)
        c.saveGState(); c.addPath(disc(at, r * 0.72)); c.clip()
        fill(disc(CGPoint(x: at.x - r * 0.12, y: at.y - r * 0.12), r * 0.62), 0xF4FBFF)
        fill(disc(CGPoint(x: at.x + r * 0.2, y: at.y - r * 0.2), r * 0.52), 0x8CC8F4)
        c.restoreGState()
    }
}

private extension CGPath {
    func moved(_ by: CGPoint) -> CGPath { var t = CGAffineTransform(translationX: by.x, y: by.y); return copy(using: &t) ?? self }
}
