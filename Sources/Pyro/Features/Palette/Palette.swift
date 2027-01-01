import AppKit
import SwiftUI
import PyroCore

/// The command bar: a floating search field over whatever app is in front.
@MainActor @Observable
final class Palette {
    enum Mode { case everything, clipboard }
    struct Result: Identifiable {
        var id: String
        var title: String
        var detail: String
        var symbol: String
        var hint = "Run"
        var run: @MainActor () -> Void
    }

    var query = "" { didSet { selection = 0 } }
    var selection = 0
    private(set) var mode: Mode = .everything
    private(set) var shownCount = 0
    @ObservationIgnored private var panel: KeyPanel?
    @ObservationIgnored unowned var model: AppModel!

    private final class KeyPanel: NSPanel {
        override var canBecomeKey: Bool { true }
        var onResign: (() -> Void)?
        override func resignKey() { super.resignKey(); onResign?() }
    }

    func toggle(_ mode: Mode) { panel?.isVisible == true && self.mode == mode ? hide() : show(mode) }

    func show(_ mode: Mode) {
        self.mode = mode
        query = ""; selection = 0; shownCount += 1
        if panel == nil {
            let p = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 420), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = true
            p.level = .modalPanel; p.isReleasedWhenClosed = false; p.hidesOnDeactivate = false
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            p.contentView = NSHostingView(rootView: PaletteView().environment(model))
            p.onResign = { [weak self] in self?.hide() }
            panel = p
        }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        if let f = screen?.visibleFrame, let p = panel { p.setFrameOrigin(NSPoint(x: f.midX - p.frame.width / 2, y: f.minY + f.height * 0.72 - p.frame.height / 2)) }
        panel?.makeKeyAndOrderFront(nil)
    }

    func hide() { panel?.orderOut(nil) }

    func runSelected(_ results: [Result]) {
        guard results.indices.contains(selection) else { return }
        let r = results[selection]
        hide()
        // Let the app underneath take focus back before acting on it.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { r.run() }
    }

    var results: [Result] { mode == .clipboard ? clips : everything }

    private var clips: [Result] {
        model.clipboard.history.search(query).prefix(50).map { e in
            .init(id: e.id.uuidString, title: e.text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "\n", with: " "),
                  detail: [e.source, e.date.formatted(.relative(presentation: .named))].compactMap { $0 }.joined(separator: " · "),
                  symbol: e.pinned ? "pin.fill" : "doc.on.clipboard", hint: model.permissions.accessibility ? "Paste" : "Copy") { [model] in model!.clipboard.paste(e.text) }
        }
    }

    private var everything: [Result] {
        let text = query.trimmingCharacters(in: .whitespaces)
        var top: [Result] = []
        if let v = Calculator.evaluate(text) {
            let answer = v.formatted(.number.grouping(.never).precision(.fractionLength(0...8)))
            top.append(.init(id: "calc", title: answer, detail: text, symbol: "equal", hint: "Copy") { [model] in model!.clipboard.copy(answer) })
        }
        let items = model.launcher.items
        if let (item, rest) = Matcher.keyword(text, in: items) {
            top.append(launch(item, rest, title: item.kind == .search && !rest.isEmpty ? "Search \(item.title) for “\(rest)”" : item.title))
        }
        let actions = QuickActions.all(model).compactMap { a -> (Int, Result)? in
            let s = text.isEmpty ? (a.group == .pyro ? 1 : nil) : [Matcher.score(text, a.title), Matcher.score(text, a.words).map { $0 - 200 }].compactMap { $0 }.filter { $0 > 20 }.max()
            return s.map { ($0, Result(id: a.id, title: a.title, detail: a.detail.isEmpty ? a.group.rawValue : a.detail, symbol: a.symbol, run: a.run)) }
        }
        let links = text.isEmpty ? [] : items.compactMap { i -> (Int, Result)? in
            guard !top.contains(where: { $0.id == i.id.uuidString }), let s = Matcher.score(text, i.title), s > 20 else { return nil }
            return (s + 20, launch(i, "", title: i.title))
        }
        let snippets = text.isEmpty ? [] : model.snippets.items.compactMap { s -> (Int, Result)? in
            guard let score = Matcher.score(text, s.title), score > 20 else { return nil }
            return (score + 30, Result(id: s.id.uuidString, title: s.title, detail: "Snippet", symbol: "text.quote", hint: model.permissions.accessibility ? "Paste" : "Copy") { [model] in model!.clipboard.paste(model!.snippets.text(s)) })
        }
        var found = (actions + links + snippets).enumerated().sorted { ($0.element.0, -$0.offset) > ($1.element.0, -$1.offset) }.map(\.element.1)
        if !text.isEmpty, top.isEmpty {
            // Nothing obvious? Offer the words to the first few search engines.
            found += items.filter { $0.kind == .search }.prefix(3).map { i in
                var r = launch(i, text, title: "Search \(i.title) for “\(text)”"); r.id = "search." + r.id; return r
            }
        }
        return Array((top + found).prefix(30))
    }

    private func launch(_ i: LauncherItem, _ q: String, title: String) -> Result {
        .init(id: i.id.uuidString, title: title, detail: i.keyword.isEmpty ? i.kind.title : "\(i.kind.title) · \(i.keyword)", symbol: i.kind.symbol, hint: "Open") { [model] in model!.launcher.open(i, query: q) }
    }
}

struct PaletteView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var focused: Bool

    var body: some View {
        @Bindable var p = model.palette
        let results = p.results
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: p.mode == .clipboard ? "doc.on.clipboard" : "flame.fill").font(.system(size: 18)).foregroundStyle(Design.ember)
                TextField(p.mode == .clipboard ? "Search what you copied" : "Type a command, a sum, or “gs” and a topic", text: $p.query)
                    .textFieldStyle(.plain).font(.system(size: 20)).focused($focused)
                    .onSubmit { p.runSelected(results) }
                    .onKeyPress(.downArrow) { p.selection = min(results.count - 1, p.selection + 1); return .handled }
                    .onKeyPress(.upArrow) { p.selection = max(0, p.selection - 1); return .handled }
                    .onKeyPress(.escape) { p.query.isEmpty ? p.hide() : (p.query = ""); return .handled }
            }
            .padding(.horizontal, 20).frame(height: 60)
            Rectangle().fill(Design.hairline).frame(height: 1)
            if results.isEmpty {
                Text(empty).font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(30).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { i, r in
                                row(r, on: i == p.selection).id(r.id)
                                    .onTapGesture { p.selection = i; p.runSelected(results) }
                                    .accessibilityElement(children: .combine)
                                    .accessibilityAction { p.selection = i; p.runSelected(results) }
                                    .accessibilityAddTraits(i == p.selection ? [.isButton, .isSelected] : .isButton)
                            }
                        }
                        .padding(8)
                    }
                    .onChange(of: p.selection) { _, i in if results.indices.contains(i) { proxy.scrollTo(results[i].id) } }
                }
            }
        }
        .frame(width: 640, height: 420)
        .background(VisualEffect(material: .popover))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.12)))
        .tint(Design.ember)
        .onAppear { focused = true }
        .onChange(of: p.shownCount) { focused = true }
    }

    private var empty: String {
        if model.palette.mode == .everything { return "No matches." }
        return model.clipboard.enabled ? "Nothing copied yet." : "Clipboard history is off. Turn it on from the Clipboard page in Pyro."
    }

    private func row(_ r: Palette.Result, on: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: r.symbol).accessibilityHidden(true).font(.system(size: 14)).frame(width: 22).foregroundStyle(on ? Design.ember : .secondary)
            Text(r.title).font(.system(size: 14)).lineLimit(1)
            Spacer(minLength: 12)
            Text(on ? "\(r.hint) ↩" : r.detail).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
        }
        .padding(.horizontal, 12).frame(height: 36)
        .background(on ? Color.primary.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
    }
}

struct VisualEffect: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material; v.blendingMode = .behindWindow; v.state = .active
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) { v.material = material }
}
