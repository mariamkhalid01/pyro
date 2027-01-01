import AppKit
import Observation
import PyroCore
import SwiftUI

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// The colours a dragon brings with it. The ground is always the colour of its wings, and the accent is its fire.
struct LairColours {
    let ground, deep, lift, flame, ink, text, soft: NSColor

    private init(_ ground: Int, _ deep: Int, _ lift: Int, _ flame: Int, _ ink: Int, _ text: Int, _ soft: Int) {
        self.ground = NSColor(hex: ground); self.deep = NSColor(hex: deep); self.lift = NSColor(hex: lift)
        self.flame = NSColor(hex: flame); self.ink = NSColor(hex: ink); self.text = NSColor(hex: text); self.soft = NSColor(hex: soft)
    }

    private static let all: [DragonLook: LairColours] = [
        .ember: .init(0x0F2C35, 0x0A2129, 0x18404C, 0xFFB23E, 0x2C1503, 0xF8EEDC, 0xA9C0BE),
        .moss: .init(0x2A1B33, 0x1F1326, 0x3D2A49, 0xC8EE6B, 0x1D2706, 0xF3F5E4, 0xC2B3CB),
        .frost: .init(0x14223F, 0x0E1930, 0x213458, 0xA9DCFF, 0x0A2338, 0xEEF4FC, 0xAAB9D3),
        .amethyst: .init(0x11352A, 0x0B271F, 0x1B4B3C, 0xF0B4FF, 0x310B3B, 0xF6EDF8, 0xA8C6B9),
        .gold: .init(0x21244D, 0x181A3B, 0x31366A, 0xFFD84A, 0x2B2100, 0xFBF4DA, 0xB5B8D8),
        .shadow: .init(0x33151F, 0x240E16, 0x4A2230, 0xB9F3E1, 0x0C2B22, 0xF8ECEE, 0xCFB0B8),
    ]
    static func of(_ look: DragonLook) -> LairColours { all[look]! }
}

/// Which dragon's colours the app is wearing. Views that read a `Design` colour refresh when this changes.
@Observable
final class Lair {
    static let shared = Lair()
    private(set) var look = DragonLook.ember
    /// The dragon on duty, whether or not the app follows its colours.
    private(set) var dragon = DragonLook.ember
    var colours: LairColours { .of(look) }

    func refresh() {
        let worn = Prefs.dragonLook, wanted = Prefs.lairFollowsDragon ? worn : .ember
        if dragon != worn { dragon = worn }
        if look != wanted { look = wanted }
    }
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
    private static var c: LairColours { Lair.shared.colours }
    static var surface: NSColor { c.deep }
    static var border: NSColor { c.lift }
    static var flame: NSColor { c.flame }
    static var cream: NSColor { c.text }
    static var track: NSColor { c.lift }
    static let warning = NSColor(hex: 0xFFC45C)
}
