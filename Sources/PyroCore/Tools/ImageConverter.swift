import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum ImageFormat: String, CaseIterable, Identifiable, Sendable {
    case jpeg = "JPEG", heic = "HEIC", png = "PNG"
    public var id: String { rawValue }
    var type: UTType { switch self { case .jpeg: .jpeg; case .heic: .heic; case .png: .png } }
    var ext: String { switch self { case .jpeg: "jpg"; case .heic: "heic"; case .png: "png" } }
    public var lossy: Bool { self != .png }
}

/// Writes smaller or converted copies. Originals are never changed.
public enum ImageConverter {
    public struct Problem: LocalizedError { public let errorDescription: String? }
    public struct Result: Sendable { public let path: String; public let before: Int64; public let after: Int64 }

    /// Location, camera and other embedded details are left out of the copy. The colour profile is kept.
    public static func convert(_ path: String, to format: ImageFormat, quality: Double, maxSide: Int?) throws -> Result {
        let url = URL(fileURLWithPath: path)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(source) > 0,
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = info[kCGImagePropertyPixelWidth] as? Int, let h = info[kCGImagePropertyPixelHeight] as? Int else { throw Problem(errorDescription: "This is not an image Pyro can read.") }
        if let t = CGImageSourceGetType(source), UTType(t as String)?.conforms(to: .gif) == true, CGImageSourceGetCount(source) > 1 {
            throw Problem(errorDescription: "Animated images would lose their animation.")
        }
        let side = min(max(w, h), maxSide ?? .max)
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side]
        guard var image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw Problem(errorDescription: "This image could not be opened.") }
        if format == .jpeg, ![.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo) { image = onWhite(image) ?? image }

        let data = NSMutableData()
        guard let out = CGImageDestinationCreateWithData(data, format.type.identifier as CFString, 1, nil) else { throw Problem(errorDescription: "This Mac cannot write \(format.rawValue) files.") }
        CGImageDestinationAddImage(out, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(out) else { throw Problem(errorDescription: "The \(format.rawValue) copy could not be made.") }
        let target = freeName(url, format.ext)
        try (data as Data).write(to: target, options: .withoutOverwriting)
        let before = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? Int64) ?? 0
        return Result(path: target.path, before: before, after: Int64(data.length))
    }

    private static func onWhite(_ i: CGImage) -> CGImage? {
        guard let space = i.colorSpace?.model == .rgb ? i.colorSpace : CGColorSpace(name: CGColorSpace.sRGB),
              let c = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        let r = CGRect(x: 0, y: 0, width: i.width, height: i.height)
        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); c.fill(r); c.draw(i, in: r)
        return c.makeImage()
    }

    private static func freeName(_ url: URL, _ ext: String) -> URL {
        let folder = url.deletingLastPathComponent(), stem = url.deletingPathExtension().lastPathComponent
        var n = 1
        while true {
            let u = folder.appendingPathComponent("\(stem) copy\(n == 1 ? "" : " \(n)").\(ext)")
            if !FileManager.default.fileExists(atPath: u.path) { return u }
            n += 1
        }
    }
}
