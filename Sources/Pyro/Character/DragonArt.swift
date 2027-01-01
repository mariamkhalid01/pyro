import AppKit
import CoreImage
import PyroCore

/// The dragon's pictures, coloured to match the chosen look. Main thread only.
enum DragonArt {
    private static var cache: [String: NSImage] = [:]
    private static let context = CIContext()

    static func load(_ name: String) -> NSImage? {
        let bundled = Bundle.main.resourceURL?.appendingPathComponent("Art/\(name).png")
        if let bundled, FileManager.default.fileExists(atPath: bundled.path) { return NSImage(contentsOf: bundled) }
        guard let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Art") else { return nil }
        return NSImage(contentsOf: url)
    }

    static func image(_ name: String, look: DragonLook) -> NSImage? {
        let key = name + "/" + look.rawValue
        if let hit = cache[key] { return hit }
        guard let plain = load(name) else { return nil }
        let image = look == .ember ? plain : tinted(plain, look) ?? plain
        cache[key] = image
        return image
    }

    private static func tinted(_ image: NSImage, _ look: DragonLook) -> NSImage? {
        guard let source = bitmap(image) else { return nil }
        let t = look.tint
        let out = CIImage(cgImage: source)
            .applyingFilter("CIHueAdjust", parameters: [kCIInputAngleKey: t.hue])
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: t.saturation, kCIInputBrightnessKey: t.brightness])
        guard let result = context.createCGImage(out, from: CGRect(x: 0, y: 0, width: source.width, height: source.height)) else { return nil }
        return NSImage(cgImage: result, size: image.size)
    }

    static func bitmap(_ image: NSImage?) -> CGImage? {
        guard let image else { return nil }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }
}
