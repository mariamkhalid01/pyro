import PyroCore
import SwiftUI

/// A dragon inside a window. It moves like the one on the desktop, and reacts when clicked.
struct LivingDragon: NSViewRepresentable {
    var pose = "idle"
    let look: DragonLook
    /// Change this to make it jump for joy.
    var cheers = 0

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var cheers = 0 }

    func makeNSView(context: Context) -> DinoView {
        let v = DinoView(frame: .zero)
        v.setAccessibilityElement(false)
        context.coordinator.cheers = cheers
        return v
    }
    func updateNSView(_ v: DinoView, context: Context) {
        v.look = look
        v.fixedPose = pose
        if !v.isActive { v.setActive(true) }
        if context.coordinator.cheers != cheers { context.coordinator.cheers = cheers; v.react(.happy); v.sparkle() }
    }
    static func dismantleNSView(_ v: DinoView, coordinator: Coordinator) { v.setActive(false) }
}

/// An egg that has not hatched yet. Its shell gives a hint about who is inside, and it cracks as the day gets closer.
struct EggView: View {
    let look: DragonLook
    /// From 0, freshly laid, to 1, about to hatch.
    var growth: Double

    var body: some View {
        Canvas { g, size in
            let h = size.height, w = h * 0.78, x0 = (size.width - w) / 2
            func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x0 + x * w, y: y * h) }
            var egg = Path()
            egg.move(to: at(0.5, 0.01))
            egg.addCurve(to: at(1, 0.62), control1: at(0.8, 0.01), control2: at(1, 0.34))
            egg.addCurve(to: at(0.5, 1), control1: at(1, 0.87), control2: at(0.78, 1))
            egg.addCurve(to: at(0, 0.62), control1: at(0.22, 1), control2: at(0, 0.87))
            egg.addCurve(to: at(0.5, 0.01), control1: at(0, 0.34), control2: at(0.2, 0.01))
            let (shell, shade, mark) = colours
            g.fill(egg, with: .color(shell))
            g.drawLayer { l in
                l.clip(to: egg)
                pattern(&l, at, h, mark)
                // Shaded on the lower right, as if lit by the moon.
                var s = Path(CGRect(x: x0 - w, y: -h, width: w * 3, height: h * 3)); s.addEllipse(in: CGRect(x: x0 - w * 0.28, y: -h * 0.2, width: w * 1.12, height: h * 1.08))
                l.fill(s, with: .color(shade.opacity(0.55)), style: FillStyle(eoFill: true))
                l.fill(Path(ellipseIn: CGRect(x: x0 + w * 0.2, y: h * 0.14, width: w * 0.16, height: h * 0.2)).applying(.identity), with: .color(.white.opacity(0.28)))
            }
            g.stroke(egg, with: .color(shade), lineWidth: max(1.2, h * 0.016))
            if growth > 0.15 {
                let points: [CGPoint] = [at(0.02, 0.44), at(0.14, 0.5), at(0.22, 0.41), at(0.34, 0.52), at(0.44, 0.42), at(0.55, 0.53), at(0.65, 0.43), at(0.77, 0.52), at(0.87, 0.42), at(0.98, 0.49)]
                let crack = Path { $0.addLines(points) }.trimmedPath(from: 0, to: min(1, (growth - 0.15) / 0.85))
                g.stroke(crack, with: .color(shade), style: StrokeStyle(lineWidth: max(1.5, h * 0.026), lineCap: .round, lineJoin: .round))
                g.stroke(crack, with: .color(Color(nsColor: LairColours.of(look).flame)), style: StrokeStyle(lineWidth: max(0.6, h * 0.01), lineCap: .round, lineJoin: .round))
            }
        }
        .aspectRatio(0.82, contentMode: .fit)
    }

    private var colours: (Color, Color, Color) {
        let hex: (Int, Int, Int)
        switch look {
        case .ember: hex = (0xE8573A, 0x6E1D14, 0xFFB23E)
        case .moss: hex = (0x86BF62, 0x2F4A1C, 0xC8EE6B)
        case .frost: hex = (0xC4E4F8, 0x46709B, 0xFFFFFF)
        case .amethyst: hex = (0xA56BDB, 0x4B1E70, 0xE9C4FF)
        case .gold: hex = (0xF3C552, 0x80570F, 0xFFF0B8)
        case .shadow: hex = (0x4B455C, 0x1B1624, 0xB9F3E1)
        }
        return (Color(nsColor: NSColor(hex: hex.0)), Color(nsColor: NSColor(hex: hex.1)), Color(nsColor: NSColor(hex: hex.2)))
    }

    private func pattern(_ g: inout GraphicsContext, _ at: (CGFloat, CGFloat) -> CGPoint, _ h: CGFloat, _ mark: Color) {
        func poly(_ pts: [(CGFloat, CGFloat)]) -> Path { Path { $0.addLines(pts.map { at($0.0, $0.1) }); $0.closeSubpath() } }
        func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path { let c = at(x, y); return Path(ellipseIn: CGRect(x: c.x - r * h, y: c.y - r * h, width: 2 * r * h, height: 2 * r * h)) }
        switch look {
        case .ember: for x in [0.1, 0.36, 0.62, 0.88] as [CGFloat] { g.fill(poly([(x - 0.17, 1.02), (x, 0.66 + abs(x - 0.5) * 0.1), (x + 0.17, 1.02)]), with: .color(mark)) }
        case .moss: for (x, y, r) in [(0.3, 0.3, 0.05), (0.66, 0.24, 0.035), (0.76, 0.66, 0.06), (0.22, 0.7, 0.045), (0.5, 0.8, 0.05), (0.5, 0.58, 0.03)] as [(CGFloat, CGFloat, CGFloat)] { g.fill(dot(x, y, r), with: .color(mark)) }
        case .frost: for y in [0.24, 0.66, 0.82] as [CGFloat] { g.stroke(Path { p in p.addLines((0...8).map { at(CGFloat($0) / 8, y + ($0 % 2 == 0 ? 0.045 : -0.045)) }) }, with: .color(mark), lineWidth: h * 0.022) }
        case .amethyst: for (x, y) in [(0.3, 0.28), (0.68, 0.3), (0.5, 0.66), (0.16, 0.68), (0.84, 0.7), (0.34, 0.88), (0.68, 0.9)] as [(CGFloat, CGFloat)] { g.fill(poly([(x, y - 0.1), (x + 0.085, y), (x, y + 0.1), (x - 0.085, y)]), with: .color(mark.opacity(0.85))) }
        case .gold:
            for y in [0.2, 0.68] as [CGFloat] { g.fill(poly([(0, y), (1, y), (1, y + 0.1), (0, y + 0.1)]), with: .color(mark)) }
            for x in [0.2, 0.4, 0.6, 0.8] as [CGFloat] { g.fill(dot(x, 0.73, 0.02), with: .color(Color(nsColor: NSColor(hex: 0x6A7BFF)))) }
        case .shadow:
            for (x, y) in [(0.3, 0.22), (0.7, 0.28), (0.2, 0.74), (0.58, 0.86), (0.84, 0.66)] as [(CGFloat, CGFloat)] { g.fill(dot(x, y, 0.013), with: .color(mark)) }
            // Something is looking out.
            for x in [0.37, 0.63] as [CGFloat] { g.fill(poly([(x - 0.09, 0.6), (x, 0.565), (x + 0.09, 0.6), (x, 0.635)]), with: .color(mark)) }
        }
    }
}
