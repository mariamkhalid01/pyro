import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    let finish: () -> Void
    @State private var step = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch step {
                case 0: welcome
                case 1: promises
                default: access
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)
            HStack {
                if step > 0 { Button("Back") { go(-1) }.controlSize(.large) }
                Spacer()
                Button(step == 2 ? "Open Pyro" : "Continue") { step == 2 ? finish() : go(1) }
                    .buttonStyle(.ember).keyboardShortcut(.defaultAction)
            }
            .padding(20)
        }
        .frame(width: 540, height: 440)
        .tint(Design.ember)
    }

    private func go(_ by: Int) { withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { step += by } }

    private var welcome: some View {
        VStack(spacing: 18) {
            DragonImage(name: "flyUp").frame(height: 210).accessibilityHidden(true)
            Text("Meet Pyro").font(.system(size: 28, weight: .semibold))
            Text("A free toolkit for your Mac, looked after by a small dragon.").foregroundStyle(.secondary)
        }
        .padding(.top, 24)
    }

    private var promises: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("How Pyro behaves").font(.system(size: 24, weight: .semibold))
            point("trash", "Nothing is removed without you", "You see every file first and confirm. Cleaned files go to the Trash, so you can put them back.")
            point("lock", "Your data stays here", "No account, no analytics. Everything is saved on this Mac.")
            point("checkmark.seal", "Only real numbers", "No fake memory boosts or invented problems.")
        }
        .padding(.horizontal, 48)
    }

    private var access: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Optional access").font(.system(size: 24, weight: .semibold))
            Text("You can skip both and turn them on later in Settings.").foregroundStyle(.secondary)
            PermissionRow(title: "Accessibility", why: "To block key presses while you clean the keyboard.", granted: model.permissions.accessibility) { model.permissions.askForAccessibility() }
            PermissionRow(title: "Full Disk Access", why: "So scans can see folders macOS protects.", granted: model.permissions.fullDisk) { SystemSettings.fullDisk.open() }
            Divider()
            Toggle("Open Pyro at login", isOn: Binding(get: { model.permissions.opensAtLogin }, set: { model.permissions.setOpensAtLogin($0) }))
        }
        .padding(.horizontal, 48)
    }

    private func point(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(Design.ember).frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 14, weight: .semibold))
                Text(detail).font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
