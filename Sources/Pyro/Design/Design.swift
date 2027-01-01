import PyroCore
import SwiftUI

/// Pyro's look: native controls and system greys, with ember kept for the one thing that matters on a screen.
enum Design {
    static let ember = Color(nsColor: PyroTheme.ember)
    static let gold = Color(nsColor: PyroTheme.gold)
    static let teal = Color(nsColor: PyroTheme.teal)
    /// The two chart colours, checked for colour-blind separation and contrast in both appearances.
    static let seriesA = adaptive(light: 0xE04A26, dark: 0xFA5933)
    static let seriesB = adaptive(light: 0x008C7D, dark: 0x12A594)
    static let hairline = Color.primary.opacity(0.08)
    static let fill = Color.primary.opacity(0.045)
    static let radius: CGFloat = 10
    static let gutter: CGFloat = 36

    private static func adaptive(light: Int, dark: Int) -> Color {
        func make(_ hex: Int) -> NSColor {
            NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? make(dark) : make(light) })
    }
}

/// A scrolling page with a title, a one-line explanation and optional actions.
struct Page<Content: View, Actions: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var actions: Actions
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                PageHeader(title: title, subtitle: subtitle) { actions }
                content
            }
            .padding(.horizontal, Design.gutter)
            .padding(.top, 12).padding(.bottom, 36)
            .frame(maxWidth: 940, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

extension Page where Actions == EmptyView {
    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.init(title: title, subtitle: subtitle, actions: { EmptyView() }, content: content)
    }
}

/// A page whose content fills the height itself, such as a long list.
struct FixedPage<Content: View, Actions: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var actions: Actions
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageHeader(title: title, subtitle: subtitle) { actions }
                .padding(.horizontal, Design.gutter)
                .padding(.top, 12).padding(.bottom, 18)
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct PageHeader<Actions: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var actions: Actions

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 26, weight: .semibold)).accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            actions
        }
    }
}

/// A titled run of related rows.
struct RowGroup<Content: View>: View {
    var title: String?
    var footnote: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title { Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary) }
            VStack(spacing: 0) { content }
                .background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
                .overlay(RoundedRectangle(cornerRadius: Design.radius).strokeBorder(Design.hairline))
            if let footnote { Text(footnote).font(.system(size: 11)).foregroundStyle(.secondary) }
        }
    }
}

/// One line inside a `RowGroup`: symbol, title, detail and a trailing control.
struct Row<Trailing: View>: View {
    var symbol: String?
    var tint: Color = .secondary
    let title: String
    var detail: String?
    var last = false
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 15)).foregroundStyle(tint).frame(width: 22)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13)).lineLimit(1).truncationMode(.middle)
                if let detail {
                    Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            trailing
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Design.hairline).frame(height: 1).padding(.leading, symbol == nil ? 14 : 48) }
        }
    }
}

/// A number with its meaning underneath.
struct Figure: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(.system(size: 24, weight: .medium)).monospacedDigit().contentTransition(.numericText())
            Text(label).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The dragon, a sentence and a next step, for screens with nothing on them yet.
struct EmptyState<Action: View>: View {
    var art = "idle"
    let title: String
    let message: String
    @ViewBuilder var action: Action

    var body: some View {
        VStack(spacing: 14) {
            DragonImage(name: art).frame(height: 104).accessibilityHidden(true)
            VStack(spacing: 5) {
                Text(title).font(.system(size: 17, weight: .semibold))
                Text(message).font(.system(size: 13)).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).frame(maxWidth: 400)
                    .fixedSize(horizontal: false, vertical: true)
            }
            action
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Progress for a scan that can be stopped.
struct ScanningState: View {
    let title: String
    let detail: String
    let cancel: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ProgressView().controlSize(.regular)
            Text(title).font(.system(size: 15, weight: .medium))
            Text(detail).font(.system(size: 12)).foregroundStyle(.secondary).monospacedDigit()
                .lineLimit(1).truncationMode(.middle).frame(maxWidth: 440)
            Button("Stop", action: cancel).keyboardShortcut(.cancelAction)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct DragonImage: View {
    let name: String
    @AppStorage(Prefs.Key.dragonLook) private var look = DragonLook.ember
    var body: some View {
        if let image = DragonArt.image(name, look: look) {
            Image(nsImage: image).resizable().interpolation(.high).scaledToFit()
        }
    }
}

/// The main action on a screen.
struct EmberButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 16).padding(.vertical, 8)
            .foregroundStyle(Color(red: 0.16, green: 0.05, blue: 0.02))
            .background(Design.ember.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 8))
            .opacity(enabled ? 1 : 0.4)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == EmberButtonStyle { static var ember: EmberButtonStyle { .init() } }

extension Int64 {
    /// Finder-style size, such as "1.2 GB".
    var bytes: String { ByteCountFormatter.string(fromByteCount: self, countStyle: .file) }
}

extension TimeInterval {
    /// "1 h 25 min", or "0 min".
    var hoursMinutes: String {
        let m = Int(self / 60)
        return m >= 60 ? "\(m / 60) h \(m % 60) min" : "\(m) min"
    }
}

extension Int {
    /// "1 file", "3 files".
    func counted(_ noun: String, _ plural: String? = nil) -> String { "\(formatted()) \(self == 1 ? noun : plural ?? noun + "s")" }
}
