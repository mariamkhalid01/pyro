import AppKit
import SwiftUI

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Pyro's own colours. The ground is the colour of his wings, and the accent is his fire.
struct LairColours {
    let ground, deep, lift, flame, ink, text, soft: NSColor

    static let pyro = LairColours(ground: NSColor(hex: 0x0F2C35), deep: NSColor(hex: 0x0A2129), lift: NSColor(hex: 0x18404C),
                                  flame: NSColor(hex: 0xFFB23E), ink: NSColor(hex: 0x2C1503), text: NSColor(hex: 0xF8EEDC), soft: NSColor(hex: 0xA9C0BE))
}

extension NSColor {
    convenience init(hex: Int) {
        self.init(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
    func mixed(_ amount: CGFloat, with other: NSColor) -> NSColor { blended(withFraction: amount, of: other) ?? self }
    static func adaptive(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light }
    }
}

/// Fixed colours for the small panels that float over other apps, where the background is unknown.
enum PyroTheme {
    private static let c = LairColours.pyro
    static var surface: NSColor { c.deep }
    static var border: NSColor { c.lift }
    static var flame: NSColor { c.flame }
    static var cream: NSColor { c.text }
    static var track: NSColor { c.lift }
    static let warning = NSColor(hex: 0xFFC45C)
}
