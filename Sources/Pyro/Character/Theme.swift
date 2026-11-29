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

struct CleaningCard: View {
    let unlock: () -> Void
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(0..<18) { i in
                    Rectangle().fill(Color(nsColor: i.isMultiple(of: 2) ? PyroTheme.gold : PyroTheme.surface))
                }
            }.frame(height: 8).clipShape(RoundedRectangle(cornerRadius: 4))
            Image(systemName: "keyboard.badge.ellipsis").font(.system(size: 28)).foregroundStyle(Color(nsColor: PyroTheme.gold))
            Text("Keyboard cleaning").font(.system(size: 19, weight: .bold))
            Text("Keyboard input is blocked.\nAutomatic unlock after 60 seconds.").font(.system(size: 12)).multilineTextAlignment(.center)
            Button(action: unlock) {
                Label("Unlock keyboard", systemImage: "lock.open").font(.system(size: 14, weight: .semibold)).padding(10).frame(maxWidth: .infinity)
                    .background(Color(nsColor: PyroTheme.ember), in: RoundedRectangle(cornerRadius: 9)).foregroundStyle(Color(nsColor: PyroTheme.surface))
            }.buttonStyle(.plain)
            Text("Control + Option + Shift + Esc").font(.system(size: 11)).foregroundStyle(Color(nsColor: PyroTheme.gold))
        }.padding(18).frame(width: 300, height: 230).foregroundStyle(Color(nsColor: PyroTheme.cream))
            .background(Color(nsColor: PyroTheme.surface), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color(nsColor: PyroTheme.border), lineWidth: 1))
    }
}
