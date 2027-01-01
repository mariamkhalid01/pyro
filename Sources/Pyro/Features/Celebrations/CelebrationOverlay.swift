import AppKit
import PyroCore
import SwiftUI

/// Fireworks over the whole screen. Two windows: the sky, which lets every click through, and a small card with the
/// message and a button. Neither can take the keyboard, so whatever you were typing keeps going where it was.
@MainActor
final class CelebrationOverlay {
    static let length: TimeInterval = 14
    private let sky: DinoPanel
    private let card: DinoPanel
    private let done: () -> Void
    private var timer: Timer?
    private var finished = false

    init(_ celebration: Celebration, look: DragonLook, on screen: NSScreen, done: @escaping () -> Void) {
        self.done = done
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        sky = .floating(size: screen.frame.size)
        sky.setFrame(screen.frame, display: false)
        sky.ignoresMouseEvents = true
        let view = FireworksView(frame: NSRect(origin: .zero, size: screen.frame.size), look: look)
        sky.contentView = view

        let size = CelebrationCard.size
        card = .floating(size: size)
        card.hasShadow = true
        card.setFrameOrigin(NSPoint(x: screen.visibleFrame.midX - size.width / 2, y: screen.visibleFrame.midY - size.height / 2))
        card.contentView = FirstMouseHostingView(rootView: CelebrationCard(celebration: celebration, look: look) { [weak self] in self?.finish() })
        card.alphaValue = 0

        if !still { sky.orderFrontRegardless(); view.play() }
        card.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { $0.duration = 0.6; card.animator().alphaValue = 1 }
        NSAccessibility.post(element: card, notification: .announcementRequested, userInfo: [.announcement: celebration.title, .priority: NSAccessibilityPriorityLevel.medium.rawValue])
        // With motion reduced there is only the card, so it stays until it is closed or a minute passes.
        let t = Timer(timeInterval: still ? 60 : Self.length, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.finish() } }
        timer = t; RunLoop.main.add(t, forMode: .common)
    }

    func finish() {
        guard !finished else { return }
        finished = true
        timer?.invalidate()
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.45; sky.animator().alphaValue = 0; card.animator().alphaValue = 0 }) { [self] in
            MainActor.assumeIsolated { sky.orderOut(nil); card.orderOut(nil); done() }
        }
    }
}

struct CelebrationCard: View {
    static let size = CGSize(width: 440, height: 340)
    let celebration: Celebration
    let look: DragonLook
    let close: () -> Void

    var body: some View {
        let c = LairColours.of(look)
        VStack(spacing: 0) {
            LairScene(look: look, ledge: 0.14)
                .overlay { Motes(look: look) }
                .overlay(alignment: .bottom) { LivingDragon(look: look, cheers: 1).frame(width: 190, height: 142).padding(.bottom, 12) }
                .frame(height: 184)
            VStack(spacing: 8) {
                Text(celebration.title).font(Design.title(27)).lineLimit(1).minimumScaleFactor(0.6)
                Text(celebration.message).font(.system(size: 13)).foregroundStyle(Color(nsColor: c.soft)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Button("Thank you", action: close).buttonStyle(FireButton(look: look)).padding(.top, 6)
            }
            .padding(.horizontal, 28).frame(maxHeight: .infinity)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .foregroundStyle(Color(nsColor: c.text)).background(Color(nsColor: c.deep))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .environment(\.colorScheme, .dark)
    }
}

/// Rockets and a dragon crossing the sky, both handed to Core Animation as one prepared sequence.
final class FireworksView: NSView {
    private let look: DragonLook
    init(frame: NSRect, look: DragonLook) { self.look = look; super.init(frame: frame); wantsLayer = true }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func play() {
        guard let layer else { return }
        let colours = DragonLook.allCases.map { LairColours.of($0).flame }
        // A little dusk, so the sparks also show on a pale wallpaper. Faint enough to keep reading through.
        layer.backgroundColor = NSColor(hex: 0x0A1020).withAlphaComponent(0.3).cgColor
        let dusk = CABasicAnimation(keyPath: "backgroundColor"); dusk.fromValue = NSColor.clear.cgColor; dusk.duration = 1
        layer.add(dusk, forKey: nil)
        for n in 0..<18 {
            let at = 0.5 + Double(n) * 0.64
            let side: CGFloat = n % 2 == 0 ? 0.24 : 0.76
            let spot = CGPoint(x: bounds.width * (side + .random(in: -0.16...0.16)), y: bounds.height * .random(in: 0.6...0.86))
            rocket(to: spot, after: at, colours[n % colours.count], in: layer)
        }
        fly(in: layer)
    }

    private func rocket(to spot: CGPoint, after delay: Double, _ colour: NSColor, in parent: CALayer) {
        let start = CACurrentMediaTime() + delay, rise = 0.9
        let trail = CALayer()
        trail.contents = Spark.image(.dot); trail.bounds = CGRect(x: 0, y: 0, width: 7, height: 22); trail.opacity = 0
        parent.addSublayer(trail)
        let up = CABasicAnimation(keyPath: "position"); up.fromValue = CGPoint(x: spot.x + .random(in: -50...50), y: 0); up.toValue = spot
        up.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.7, 0.4, 1)
        let show = CAKeyframeAnimation(keyPath: "opacity"); show.values = [0, 0.9, 0.9, 0]; show.keyTimes = [0, 0.1, 0.8, 1]
        let g = CAAnimationGroup(); g.animations = [up, show]; g.duration = rise; g.beginTime = start
        trail.add(g, forKey: nil)

        let burst = CAEmitterLayer()
        burst.frame = bounds; burst.emitterPosition = spot; burst.emitterShape = .point; burst.renderMode = .additive
        let spark = Spark.cell(.dot, colour, speed: 250, life: 1.7, rate: 1100, scale: 0.34, spread: .pi * 2)
        spark.velocityRange = 70; spark.yAcceleration = -120; spark.scaleSpeed = -0.12
        let glitter = Spark.cell(.star, .white, speed: 150, life: 2, rate: 200, scale: 0.4, spread: .pi * 2)
        glitter.yAcceleration = -60
        burst.emitterCells = [spark, glitter]
        burst.birthRate = 0
        // `birthRate` is opened for a tenth of a second, which makes one round burst.
        let pop = CAKeyframeAnimation(keyPath: "birthRate"); pop.values = [1, 1]; pop.duration = 0.11; pop.beginTime = start + rise - 0.1
        burst.add(pop, forKey: nil)
        parent.addSublayer(burst)
    }

    private func fly(in parent: CALayer) {
        for (n, pose) in ["flyDown", "fire"].enumerated() {
            guard let image = DragonArt.image(pose, look: look) else { continue }
            let w = min(460, bounds.width * 0.28), h = w * image.size.height / image.size.width
            let sprite = CALayer()
            sprite.contents = DragonArt.bitmap(image); sprite.contentsGravity = .resizeAspect
            sprite.bounds = CGRect(x: 0, y: 0, width: w, height: h); sprite.opacity = 0; sprite.zPosition = 10
            parent.addSublayer(sprite)
            let path = CGMutablePath(); path.move(to: CGPoint(x: -w, y: bounds.height * 0.5))
            path.addCurve(to: CGPoint(x: bounds.width + w, y: bounds.height * 0.82), control1: CGPoint(x: bounds.width * 0.3, y: bounds.height * 0.98), control2: CGPoint(x: bounds.width * 0.6, y: bounds.height * 0.62))
            let move = CAKeyframeAnimation(keyPath: "position"); move.path = path; move.calculationMode = .paced
            // The two pictures share one flight and trade places for a breath of fire in the middle.
            let show = CAKeyframeAnimation(keyPath: "opacity"); show.keyTimes = [0, 0.38, 0.43, 0.68, 0.73, 1]
            show.values = n == 0 ? [1, 1, 0, 0, 1, 1] : [0, 0, 1, 1, 0, 0]
            let g = CAAnimationGroup(); g.animations = [move, show]; g.duration = 6.5; g.beginTime = CACurrentMediaTime() + 1.2
            sprite.add(g, forKey: nil)
        }
    }
}
