import PyroCore
import SwiftUI

/// Pyro's look. Colours come from the dragon himself (see `LairColours`).
enum Design {
    private static func pick(_ light: @escaping (LairColours) -> NSColor, _ dark: @escaping (LairColours) -> NSColor) -> Color {
        let c = LairColours.pyro
        return Color(nsColor: .adaptive(light: light(c), dark: dark(c)))
    }

    /// Behind the page, behind the sidebar, and the surface things sit on.
    static var ground: Color { pick({ .white.mixed(0.05, with: $0.ground) }, \.ground) }
    static var deep: Color { pick({ .white.mixed(0.11, with: $0.ground) }, \.deep) }
    static var lift: Color { pick({ _ in .white }, \.lift) }
    /// The dragon's fire. Fills only, with `ink` on top.
    static var flame: Color { Color(nsColor: LairColours.pyro.flame) }
    static var ink: Color { Color(nsColor: LairColours.pyro.ink) }
    /// For icons and small marks. Fire is too pale to read on a light page, so there it is the wing colour.
    static var accent: Color { pick({ $0.ground.mixed(0.25, with: $0.lift) }, \.flame) }
    static var text: Color { pick(\.deep, \.text) }
    static var soft: Color { pick({ $0.deep.mixed(0.3, with: .white) }, \.soft) }
    static var hairline: Color { text.opacity(0.1) }
    static var fill: Color { pick({ .white.mixed(0.08, with: $0.ground) }, { $0.ground.mixed(0.5, with: $0.lift) }) }

    static let warning = Color(nsColor: .adaptive(light: NSColor(hex: 0x9A5B00), dark: PyroTheme.warning))
    static let good = Color(nsColor: .adaptive(light: NSColor(hex: 0x0B7A55), dark: NSColor(hex: 0x6FE0B0)))
    /// Second chart colour. The first is `accent`. The pair is checked for contrast and colour-blind separation.
    static let second = Color(nsColor: .adaptive(light: NSColor(hex: 0xC2571A), dark: NSColor(hex: 0x5FA8F5)))

    static let radius: CGFloat = 12
    static let gutter: CGFloat = 40

    /// Headings are set in Luminari, a medieval hand that comes with every Mac. Everything you read or press is in the system font.
    static func title(_ size: CGFloat) -> Font { .custom("Luminari", size: size) }
    static let settle = Animation.spring(response: 0.38, dampingFraction: 0.82)
}

/// A scrolling page with a heading, a one-line explanation and optional actions.
struct Page<Content: View, Actions: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var actions: Actions
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                PageHeader(title: title, subtitle: subtitle) { actions }
                content
            }
            .padding(.horizontal, Design.gutter)
            .padding(.top, 40).padding(.bottom, 40)
            .frame(maxWidth: 980, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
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
                .padding(.top, 40).padding(.bottom, 20)
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// The heading of a page. Pages that belong together are listed side by side, and the heading is how you move between them.
struct PageHeader<Actions: View>: View {
    @Environment(AppModel.self) private var model
    let title: String
    var subtitle: String?
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let family = model.section.hub.sections
            if family.count > 1 {
                HStack(alignment: .firstTextBaseline, spacing: 20) { ForEach(family) { HubTab(section: $0) } }
            } else {
                Text(title).font(Design.title(30)).foregroundStyle(Design.text).accessibilityAddTraits(.isHeader)
            }
            HStack(alignment: .center, spacing: 10) {
                if let subtitle {
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                actions
            }
            .frame(minHeight: 30)
        }
    }
}

private struct HubTab: View {
    @Environment(AppModel.self) private var model
    let section: AppSection
    @State private var hovering = false

    var body: some View {
        let on = model.section == section
        Button { model.section = section } label: {
            Text(section.short).font(.system(size: 20, weight: .semibold)).lineLimit(1).fixedSize()
                .foregroundStyle(on ? Design.text : Design.soft.opacity(hovering ? 1 : 0.75))
                .padding(.bottom, 5)
                .overlay(alignment: .bottom) { Capsule().fill(Design.accent).frame(height: 3).scaleEffect(x: on ? 1 : 0, anchor: .leading) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityLabel(section.title).accessibilityAddTraits(on ? [.isSelected, .isHeader] : [])
    }
}

/// A small heading inside a page.
struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.system(size: 14, weight: .semibold)).foregroundStyle(Design.text).accessibilityAddTraits(.isHeader) }
}

/// A titled run of related rows.
struct RowGroup<Content: View>: View {
    var title: String?
    var footnote: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title { Heading(title) }
            VStack(spacing: 0) { content }
                .background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
                .clipShape(RoundedRectangle(cornerRadius: Design.radius))
            if let footnote { Text(footnote).font(.system(size: 11)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

/// One line inside a `RowGroup`: symbol, title, detail and a trailing control.
struct Row<Trailing: View>: View {
    var symbol: String?
    var tint: Color?
    let title: String
    var detail: String?
    var last = false
    @ViewBuilder var trailing: Trailing
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 12) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 15)).foregroundStyle(tint ?? Design.soft).frame(width: 24)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(Design.text).lineLimit(1).truncationMode(.middle)
                if let detail {
                    Text(detail).font(.system(size: 11.5)).foregroundStyle(Design.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            trailing
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
        .background(hovering ? Design.text.opacity(0.04) : .clear)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Design.hairline).frame(height: 1).padding(.leading, symbol == nil ? 16 : 52) }
        }
        .onHover { hovering = $0 }
    }
}

/// A number with its meaning underneath.
struct Figure: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(.system(size: 22, weight: .semibold)).foregroundStyle(Design.text).monospacedDigit().contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 12)).foregroundStyle(Design.soft).lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A thin bar showing how much of something is used.
struct ShareBar: View {
    let fraction: Double
    var height: CGFloat = 5
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Design.text.opacity(0.12))
                Capsule().fill(Design.accent).frame(width: max(fraction > 0 ? height : 0, g.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: height)
        .animation(Design.settle, value: fraction)
        .accessibilityHidden(true)
    }
}

/// The dragon at home, a sentence and a next step, for screens with nothing on them yet.
struct EmptyState<Action: View>: View {
    var art = "idle"
    let title: String
    let message: String
    @ViewBuilder var action: Action

    var body: some View {
        VStack(spacing: 20) {
            LairScene()
                .overlay(alignment: .bottom) { LivingDragon(pose: art).frame(width: 150, height: 112).padding(.bottom, 14) }
                .frame(width: 400, height: 184)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .accessibilityHidden(true)
            VStack(spacing: 6) {
                Text(title).font(Design.title(23)).foregroundStyle(Design.text)
                Text(message).font(.system(size: 13)).foregroundStyle(Design.soft).lineSpacing(2)
                    .multilineTextAlignment(.center).frame(maxWidth: 400)
                    .fixedSize(horizontal: false, vertical: true)
            }
            action
        }
        .padding(.horizontal, 32).padding(.bottom, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Progress for a scan that can be stopped. The dragon flies until it is done.
struct ScanningState: View {
    let title: String
    let detail: String
    let cancel: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(spacing: 16) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { time in
                let t = time.date.timeIntervalSinceReferenceDate
                DragonImage(name: "flyDown").frame(width: 190, height: 110)
                    .rotationEffect(.degrees(still ? 0 : sin(t * 1.7) * 3))
                    .offset(x: still ? 0 : sin(t * 0.85) * 46, y: still ? 0 : cos(t * 1.7) * 7)
            }
            .frame(height: 130).accessibilityHidden(true)
            Text(title).font(Design.title(21)).foregroundStyle(Design.text)
            Text(detail.isEmpty ? " " : detail).font(.system(size: 12)).foregroundStyle(Design.soft).monospacedDigit()
                .lineLimit(1).truncationMode(.middle).frame(maxWidth: 440)
            ProgressView().progressViewStyle(.linear).tint(Design.accent).frame(width: 220).accessibilityLabel(title)
            Button("Stop", action: cancel).keyboardShortcut(.cancelAction)
        }
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A still picture of Pyro, wearing whatever he has on. A tall hat may reach above the frame.
struct DragonImage: View {
    let name: String
    var outfit = Wardrobe.shared.worn
    var body: some View {
        if let plain = DragonArt.plain(name), let dressed = DragonArt.dressed(name, outfit) {
            // The plain picture sets the size, so a hat never makes Pyro smaller.
            Image(nsImage: plain).resizable().scaledToFit().hidden().overlay {
                GeometryReader { g in
                    Image(nsImage: dressed).resizable().interpolation(.high)
                        .frame(width: g.size.width * (1 + 2 * DragonArt.margin), height: g.size.height * (1 + 2 * DragonArt.margin))
                        .position(x: g.size.width / 2, y: g.size.height / 2)
                }
                .allowsHitTesting(false)
            }
        }
    }
}

/// The main action on a screen: the one thing that burns.
struct EmberButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var hovering = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold)).lineLimit(1).fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 18).frame(minHeight: 32)
            .foregroundStyle(Design.ink)
            .background(Design.flame, in: Capsule())
            .brightness(configuration.isPressed ? -0.08 : hovering && enabled ? 0.05 : 0)
            .scaleEffect(configuration.isPressed && !still ? 0.97 : 1)
            .opacity(enabled ? 1 : 0.4)
            .contentShape(Capsule())
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.14), value: hovering)
    }
}

/// Every other button.
struct QuietButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var size
    @State private var hovering = false
    func makeBody(configuration: Configuration) -> some View {
        let small = size == .small || size == .mini
        configuration.label
            .font(.system(size: small ? 12 : 13, weight: .medium)).lineLimit(1)
            .padding(.horizontal, small ? 10 : 14).frame(minHeight: small ? 24 : 32)
            .foregroundStyle(configuration.role == .destructive ? Design.warning : Design.text)
            .background(Design.text.opacity(configuration.isPressed ? 0.2 : hovering && enabled ? 0.15 : 0.09), in: Capsule())
            .opacity(enabled ? 1 : 0.45)
            .contentShape(Capsule())
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.14), value: hovering)
    }
}

/// A switch that is lit when it is on, whether or not its window is in front. macOS greys its own out.
struct FireSwitchStyle: ToggleStyle {
    /// In a form the label sits on the left, across the whole row.
    var labelled = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.controlSize) private var size
    @Environment(\.accessibilityReduceMotion) private var still
    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn, h: CGFloat = size == .mini || size == .small ? 16 : 20
        HStack {
            if labelled { configuration.label.accessibilityHidden(true); Spacer() }
            Button { configuration.isOn.toggle() } label: {
                Capsule().fill(on ? Design.accent : Design.text.opacity(0.16))
                    .overlay(Capsule().strokeBorder(Design.text.opacity(on ? 0 : 0.28)))
                    .overlay(alignment: on ? .trailing : .leading) { Circle().fill(on ? Design.ground : Design.text).padding(3) }
                    .frame(width: h * 1.75, height: h).contentShape(Capsule())
                    // Unseen, but it is what gives the button its name in VoiceOver.
                    .background { configuration.label.labelStyle(.titleOnly).lineLimit(1).foregroundStyle(.clear).frame(width: 1, height: 1).clipped() }
            }
            .buttonStyle(.plain)
            .animation(still ? nil : .easeOut(duration: 0.16), value: on)
            .accessibilityValue(on ? "On" : "Off")
            .accessibilityAddTraits(.isToggle)
        }
        .opacity(enabled ? 1 : 0.45)
    }
}
extension ToggleStyle where Self == FireSwitchStyle { static var fire: FireSwitchStyle { .init() } }

extension ButtonStyle where Self == EmberButtonStyle { static var ember: EmberButtonStyle { .init() } }
extension ButtonStyle where Self == QuietButtonStyle { static var quiet: QuietButtonStyle { .init() } }

extension View {
    /// Pyro's colours and controls for everything inside. Goes on the root of every window and sheet.
    func pyroStyle() -> some View {
        buttonStyle(.quiet).menuStyle(.button).tint(Design.accent).foregroundStyle(Design.text)
    }
    func field() -> some View {
        textFieldStyle(.plain).font(.system(size: 13)).foregroundStyle(Design.text)
            .padding(.horizontal, 12).frame(height: 32)
            .background(Design.text.opacity(0.08), in: RoundedRectangle(cornerRadius: 9))
    }
}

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

/// The main button on a night scene, which stays dark in light mode too.
struct FireButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let c = LairColours.pyro
        configuration.label.font(.system(size: 13, weight: .semibold)).padding(.horizontal, 18).frame(height: 34)
            .foregroundStyle(Color(nsColor: c.ink)).background(Color(nsColor: c.flame), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1).contentShape(Capsule())
    }
}
