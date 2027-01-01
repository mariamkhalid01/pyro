import AppKit
import PyroCore

/// What Pyro has on right now. Every picture of him follows it, in the app and on the desktop.
@Observable
final class Wardrobe {
    static let shared = Wardrobe()
    var worn: Set<Accessory> = []
}

/// Pyro's pictures. The drawings never change; whatever he wears is drawn on top. Main thread only.
enum DragonArt {
    private static var cache: [String: NSImage] = [:]
    /// Room left on every side of a dressed picture, as a share of its size, so a tall hat is never cut off.
    static let margin: CGFloat = 0.3
    /// Accessories are drawn sharper than the original pictures.
    private static let detail: CGFloat = 2

    static func load(_ name: String) -> NSImage? {
        let bundled = Bundle.main.resourceURL?.appendingPathComponent("Art/\(name).png")
        if let bundled, FileManager.default.fileExists(atPath: bundled.path) { return NSImage(contentsOf: bundled) }
        // Beside the executable under `swift run`. Bundle.module would do this too, but it writes the builder's own folder path into the app.
        guard let url = Bundle(url: Bundle.main.bundleURL.appendingPathComponent("Pyro_Pyro.bundle"))?.url(forResource: name, withExtension: "png", subdirectory: "Art") else { return nil }
        return NSImage(contentsOf: url)
    }

    /// One pose without anything on and without a margin. Gives the picture its shape.
    static func plain(_ name: String) -> NSImage? { kept(name) { load(name) } }

    /// One pose wearing the outfit, with `margin` around it.
    static func dressed(_ name: String, _ outfit: Set<Accessory>) -> NSImage? {
        kept(name + "/" + outfit.map(\.rawValue).sorted().joined(separator: "+")) { bitmap(plain(name)).flatMap { dress($0, pose: Pose.all[name], outfit) } }
    }

    /// An accessory by itself, for the wardrobe.
    static func item(_ item: Accessory) -> NSImage? {
        kept("item/" + item.rawValue) {
            let s = 320
            guard let ctx = canvas(s, s) else { return nil }
            ctx.translateBy(x: 0, y: CGFloat(s)); ctx.scaleBy(x: 1, y: -1)
            Finery(c: ctx, pose: .stand, size: CGSize(width: s, height: s)).draw(item)
            return ctx.makeImage().map { NSImage(cgImage: $0, size: NSSize(width: s / 2, height: s / 2)) }
        }
    }

    #if DEBUG
    /// One accessory placed for a pose, without Pyro under it. The website puts these on him itself.
    static func layer(_ name: String, _ item: Accessory) -> CGImage? {
        bitmap(plain(name)).flatMap { dress($0, pose: Pose.all[name], [item], bare: true) }.flatMap(bitmap)
    }
    #endif

    static func bitmap(_ image: NSImage?) -> CGImage? {
        guard let image else { return nil }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    /// Forgets the large flying pictures, which are only needed now and then.
    static func forgetFlight() { cache = cache.filter { !$0.key.hasPrefix("fly") && !$0.key.hasPrefix("fire") } }

    private static func kept(_ key: String, _ make: () -> NSImage?) -> NSImage? {
        if let hit = cache[key] { return hit }
        // Outfits add up, so old ones are let go now and then.
        if cache.count > 60 { cache.removeAll() }
        let image = make()
        cache[key] = image
        return image
    }

    private static func canvas(_ w: Int, _ h: Int) -> CGContext? {
        CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    private static func dress(_ source: CGImage, pose: Pose?, _ outfit: Set<Accessory>, bare: Bool = false) -> NSImage? {
        let size = CGSize(width: CGFloat(source.width) * detail, height: CGFloat(source.height) * detail)
        let full = CGSize(width: (size.width * (1 + 2 * margin)).rounded(), height: (size.height * (1 + 2 * margin)).rounded())
        guard let ctx = canvas(Int(full.width), Int(full.height)) else { return nil }
        ctx.interpolationQuality = .high
        ctx.translateBy(x: size.width * margin, y: size.height * margin)
        let area = CGRect(origin: .zero, size: size)
        if !bare { ctx.draw(source, in: area) }
        // From here on the origin is at the top left, like the positions in `Pose`.
        func flipped(_ draw: () -> Void) { ctx.saveGState(); ctx.translateBy(x: 0, y: size.height); ctx.scaleBy(x: 1, y: -1); draw(); ctx.restoreGState() }
        if let pose {
            let finery = Finery(c: ctx, pose: pose, size: size)
            flipped { outfit.filter { $0.place == .neck }.forEach(finery.draw) }
            if !pose.inFront.isEmpty, outfit.contains(where: { $0.place == .neck }) {
                ctx.saveGState()
                ctx.addLines(between: pose.inFront.map { CGPoint(x: $0.x * size.width, y: (1 - $0.y) * size.height) }); ctx.closePath(); ctx.clip()
                if bare { ctx.setBlendMode(.destinationOut) }
                ctx.draw(source, in: area)
                ctx.restoreGState()
            }
            flipped { outfit.filter { $0.place == .eyes }.forEach(finery.draw); outfit.filter { $0.place == .head }.forEach(finery.draw) }
        }
        return ctx.makeImage().map { NSImage(cgImage: $0, size: full) }
    }
}
