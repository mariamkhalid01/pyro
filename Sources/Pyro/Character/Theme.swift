import AppKit
import SwiftUI

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

enum PyroTheme {
    static let surface = NSColor(srgbRed: 0.13, green: 0.10, blue: 0.12, alpha: 1)
    static let border = NSColor(srgbRed: 0.48, green: 0.21, blue: 0.18, alpha: 1)
    static let ember = NSColor(srgbRed: 0.98, green: 0.35, blue: 0.20, alpha: 1)
    static let gold = NSColor(srgbRed: 1, green: 0.76, blue: 0.36, alpha: 1)
    static let cream = NSColor(srgbRed: 1, green: 0.94, blue: 0.85, alpha: 1)
    static let teal = NSColor(srgbRed: 0.24, green: 0.61, blue: 0.60, alpha: 1)
    static let track = NSColor(srgbRed: 0.22, green: 0.15, blue: 0.17, alpha: 1)
}
