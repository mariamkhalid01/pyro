import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Prefs.Key.onboarded) private var onboarded = false

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            List(selection: Binding(get: { model.section }, set: { if let s = $0 { model.section = s } })) {
                ForEach(AppSection.groups, id: \.1) { title, sections in
                    if let title {
                        Section(title) { rows(sections) }
                    } else {
                        rows(sections)
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
            .safeAreaInset(edge: .bottom) { SidebarStatus() }
        } detail: {
            SectionView(section: model.section)
                .frame(minWidth: 560, maxWidth: .infinity, minHeight: 480, maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
        }
        .tint(Design.ember)
        .sheet(isPresented: Binding(get: { !onboarded }, set: { onboarded = !$0 })) {
            OnboardingView { onboarded = true }.environment(model)
        }
    }

    private func rows(_ sections: [AppSection]) -> some View {
        ForEach(sections) { Label($0.title, systemImage: $0.symbol).tag($0) }
    }
}

/// A running session stays visible whichever page is open.
private struct SidebarStatus: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        if model.focus.isActive {
            Button { model.section = .focus } label: {
                HStack(spacing: 8) {
                    Image(systemName: model.focus.isPaused ? "pause.fill" : "flame.fill").foregroundStyle(Design.ember)
                    Text(model.focus.phase.title)
                    Spacer()
                    Text(model.focus.display).monospacedDigit().foregroundStyle(.secondary)
                }
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 16).padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(.bar)
            .overlay(alignment: .top) { Rectangle().fill(Design.hairline).frame(height: 1) }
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
