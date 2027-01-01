import PyroCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var still
    @AppStorage(Prefs.Key.onboarded) private var onboarded = false

    var body: some View {
        HStack(spacing: 0) {
            Sidebar().frame(width: 212)
            SectionView(section: model.section)
                .id(model.section)
                .transition(.opacity)
                .frame(minWidth: 620, maxWidth: .infinity, minHeight: 520, maxHeight: .infinity)
                .background(Design.ground)
        }
        .ignoresSafeArea(.container, edges: .top)
        .animation(still ? nil : .easeOut(duration: 0.16), value: model.section)
        .animation(still ? nil : .easeInOut(duration: 0.5), value: Lair.shared.look)
        .pyroStyle()
        .sheet(isPresented: Binding(get: { !onboarded }, set: { onboarded = !$0 })) {
            OnboardingView { onboarded = true }.environment(model)
        }
    }
}

private struct Sidebar: View {
    @Environment(AppModel.self) private var model
    @Namespace private var glow

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button { model.palette.show(.everything) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                    Text("Ask Pyro")
                    Spacer()
                    Text(model.hotKeys.combos["palette"]?.text ?? "").font(.system(size: 11)).opacity(0.8)
                }
                .font(.system(size: 13)).foregroundStyle(Design.soft)
                .padding(.horizontal, 10).frame(height: 32)
                .background(Design.text.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).padding(.bottom, 14).help("Opens the command bar")
            ForEach(Hub.allCases) { SidebarItem(hub: $0, glow: glow) }
            Spacer(minLength: 8)
            Nest()
        }
        .padding(.horizontal, 12).padding(.top, 48).padding(.bottom, 12)
        .frame(maxHeight: .infinity)
        .background(Design.deep)
    }
}

private struct SidebarItem: View {
    @Environment(AppModel.self) private var model
    let hub: Hub
    let glow: Namespace.ID
    @State private var hovering = false

    var body: some View {
        let on = model.section.hub == hub
        Button { model.open(hub) } label: {
            HStack(spacing: 10) {
                Image(systemName: on ? filled : hub.symbol).font(.system(size: 14, weight: .medium)).frame(width: 20).foregroundStyle(on ? Design.accent : Design.soft)
                Text(hub.title).font(.system(size: 13.5, weight: on ? .semibold : .regular)).foregroundStyle(on ? Design.text : Design.text.opacity(0.82))
                Spacer(minLength: 4)
                if hub == .focus, model.focus.isActive {
                    Text(model.focus.display).font(.system(size: 12)).monospacedDigit().foregroundStyle(Design.soft)
                } else if hub == .dragons, !model.dragons.waiting.isEmpty {
                    Circle().fill(Design.accent).frame(width: 8, height: 8).accessibilityLabel("An egg is ready to hatch")
                }
            }
            .padding(.horizontal, 10).frame(height: 34)
            .background {
                if on { RoundedRectangle(cornerRadius: 9).fill(Design.lift).matchedGeometryEffect(id: "on", in: glow) }
                else if hovering { RoundedRectangle(cornerRadius: 9).fill(Design.text.opacity(0.05)) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(Design.settle, value: on)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var filled: String {
        switch hub { case .home: "house.fill"; case .dragons: "flame.fill"; case .actions: "bolt.fill"; case .files: "doc.text.fill"; default: hub.symbol }
    }
}

/// The dragon keeps you company at the bottom of the sidebar, and shows whatever matters now: the timer, or the next egg.
private struct Nest: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let focus = model.focus, waiting = model.dragons.waiting.first, next = model.dragonProgress.nextDragon
        Button { model.section = focus.isActive ? .focus : .dragon } label: {
            VStack(alignment: .leading, spacing: 0) {
                Group {
                    if !focus.isActive, let egg = waiting ?? next { EggView(look: egg, growth: model.dragonProgress.growth(egg)) }
                    else { DragonImage(name: !focus.isActive ? "idle" : focus.phase == .focus ? "reading" : "sleeping") }
                }
                .frame(height: 84).frame(maxWidth: .infinity).padding(.bottom, 8).accessibilityHidden(true)
                if focus.isActive {
                    line(focus.label.isEmpty ? focus.phase.title : focus.label, focus.isPaused ? "Paused at \(focus.display)" : "\(focus.display) left", 1 - focus.fractionRemaining)
                } else if let waiting {
                    line("An egg is moving", "Go and see \(waiting == .shadow ? "what" : "who") it is", 1)
                } else if let next {
                    line("\(next.title)’s egg", "\(model.dragonProgress.remaining(next).counted("session")) to go", model.dragonProgress.growth(next))
                } else {
                    line(model.dragonName, model.dragonMood.line, nil)
                }
            }
            .padding(12)
            .background(Design.text.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func line(_ title: String, _ detail: String, _ fraction: Double?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Design.text).lineLimit(1)
            Text(detail).font(.system(size: 11.5)).foregroundStyle(Design.soft).monospacedDigit().lineLimit(1)
            if let fraction { ShareBar(fraction: fraction, height: 4).padding(.top, 6) }
        }
    }
}

struct SectionView: View {
    let section: AppSection
    var body: some View {
        switch section {
        case .home: HomeView()
        case .focus: FocusView()
        case .monitor: MonitorView()
        case .dragon: DragonView()
        case .launcher: LauncherView()
        case .clipboard: ClipboardView()
        case .actions: ActionsView()
        case .automations: AutomationsView()
        case .windows: WindowsView()
        case .textTools: TextToolsView()
        case .snippets: SnippetsView()
        case .rename: RenameView()
        case .images: ImagesView()
        case .ports: PortsView()
        case .junk: JunkView()
        case .storage: StorageView()
        case .largeFiles: LargeFilesView()
        case .duplicates: DuplicatesView()
        case .uninstaller: UninstallerView()
        case .startup: StartupView()
        case .history: CleanupHistoryView()
        }
    }
}
