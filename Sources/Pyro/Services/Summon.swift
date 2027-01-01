import AppKit
import QuartzCore

// One shared flight path; all poses move in the same coordinate system.
final class DragonEntrance: NSView {
    static let duration: CFTimeInterval = 3.8
    private let body = CALayer()
    private let flight = CALayer()
    private let flame = CALayer()
    private let companion = CALayer()
    private let destination: NSRect
    private let finalArt: NSImage?
    init(frame: NSRect, destination: NSRect, finalArt: NSImage?) {
        self.destination = destination; self.finalArt = finalArt
        super.init(frame: frame)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }
    func play(completion: @escaping () -> Void) {
        guard let root = layer else { completion(); return }
        let w = bounds.width, h = bounds.height
        let scale = min(w * 0.33 / 518, h * 0.42 / 281)
        let end = CGPoint(x: destination.midX, y: destination.midY)
        let size = CGSize(width: 518 * scale, height: 281 * scale)
        let start = CGPoint(x: w + size.width * 0.65, y: h * 0.67)
        let path = CGMutablePath(); path.move(to: start)
        path.addCurve(to: end, control1: CGPoint(x: w * 0.66, y: h * 0.77), control2: CGPoint(x: w * 0.23, y: h * 0.38))
        CATransaction.begin(); CATransaction.setDisableActions(true)
        body.position = end; body.opacity = 0; root.addSublayer(body)
        configure(flight, name: "flyDown", size: size, parent: body, mirrored: true)
        configure(flame, name: "fire", size: CGSize(width: 547 * scale, height: 328 * scale), parent: body, mirrored: true)
        flame.opacity = 0; flight.opacity = 1
        companion.bounds = Self.withMargin(destination.size)
        companion.position = end; companion.contentsGravity = .resizeAspect
        companion.contents = DragonArt.bitmap(finalArt); root.addSublayer(companion)
        companion.opacity = 1
        CATransaction.commit()
        CATransaction.begin(); CATransaction.setCompletionBlock(completion)
        let move = CAKeyframeAnimation(keyPath: "position"); move.path = path; move.calculationMode = .paced
        // A single monotonic flight, slowing near the landing.
        move.timingFunction = CAMediaTimingFunction(controlPoints: 0.20, 0.30, 0.45, 1)
        move.duration = Self.duration; body.add(move, forKey: "flight")
        let finalScale = min(destination.width / size.width, destination.height / size.height)
        animate(body, key: "transform.scale", values: [1, 1, finalScale, finalScale], times: [0,0.40,0.94,1])
        animate(body, key: "opacity", values: [1,1,0,0], times: [0,0.78,0.96,1])
        animate(flight, key: "opacity", values: [1,1,0,0,1,1], times: [0,0.23,0.33,0.46,0.56,1])
        animate(flame, key: "opacity", values: [0,0,1,1,0,0], times: [0,0.23,0.33,0.46,0.56,1])
        animate(companion, key: "opacity", values: [0,0,1,1], times: [0,0.84,0.98,1])
        CATransaction.commit()
    }
    /// Dressed pictures have a margin for tall hats, so their layers are larger by the same share.
    private static func withMargin(_ size: CGSize) -> CGRect { CGRect(x: 0, y: 0, width: size.width * (1 + 2 * DragonArt.margin), height: size.height * (1 + 2 * DragonArt.margin)) }
    private func configure(_ sprite: CALayer, name: String, size: CGSize, parent: CALayer, mirrored: Bool) {
        sprite.bounds = Self.withMargin(size)
        sprite.position = .zero
        sprite.contentsGravity = .resizeAspect
        sprite.contents = DragonArt.bitmap(DragonArt.dressed(name, Wardrobe.shared.worn))
        sprite.magnificationFilter = .linear; sprite.minificationFilter = .linear
        if mirrored { sprite.transform = CATransform3DMakeScale(-1, 1, 1) }
        parent.addSublayer(sprite)
    }
    private func animate(_ sprite: CALayer, key: String, values: [CGFloat], times: [NSNumber]) {
        let a = CAKeyframeAnimation(keyPath: key)
        a.values = values.map { NSNumber(value: Double($0)) }; a.keyTimes = times; a.duration = Self.duration
        a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: times.count - 1)
        sprite.add(a, forKey: key)
    }
}
