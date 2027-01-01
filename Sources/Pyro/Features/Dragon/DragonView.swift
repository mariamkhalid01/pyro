import SwiftUI
import PyroCore

struct DragonView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Prefs.Key.dragonName) private var name = "Pyro"
    @AppStorage(Prefs.Key.dragonLook) private var look = DragonLook.ember
    @AppStorage(Prefs.Key.dragonEffect) private var effect = DragonEffect.none
    @AppStorage(Prefs.Key.dragonSize) private var size = 1.0
    @AppStorage(Prefs.Key.dragonLively) private var lively = true
    @AppStorage(Prefs.Key.dragonOnTop) private var onTop = true

    var body: some View {
        let progress = model.dragonProgress
        Page(title: name.isEmpty ? "Your dragon" : name, subtitle: model.dragonMood.line) {
            Button("Summon") { model.summon() }
        } content: {
            HStack(spacing: 32) {
                DragonImage(name: model.dragonMood == .sleepy ? "sleeping" : "idle").frame(width: 220, height: 180)
                VStack(alignment: .leading, spacing: 10) {
                    Text(progress.sessions == 0 ? "Finish a focus session to start growing." : "\(progress.sessions.counted("focus session")) together")
                        .font(.system(size: 18, weight: .medium))
                    if let next = progress.next {
                        ShareBar(fraction: next.fraction, height: 8).frame(maxWidth: 300)
                        Text("\(next.name) in \(next.remaining.counted("more session", "more sessions"))").font(.system(size: 12)).foregroundStyle(.secondary)
                    } else {
                        Text("Everything is unlocked. Legendary.").font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Colours").font(.system(size: 13, weight: .semibold)).foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 12)], spacing: 12) {
                    ForEach(DragonLook.allCases) { l in LookTile(look: l, chosen: l == look, unlocked: progress.has(l)) { look = l; model.applyDragon() } }
                }
            }
            RowGroup(title: "Appearance") {
                Row(title: "Name") { TextField("Name", text: $name).textFieldStyle(.roundedBorder).frame(width: 170).labelsHidden() }
                Row(title: "Effect", detail: effectNote(progress)) {
                    Picker("Effect", selection: $effect) { ForEach(DragonEffect.allCases.filter(progress.has)) { Text($0.title).tag($0) } }.labelsHidden().fixedSize()
                }
                Row(title: "Size", last: true) {
                    Picker("Size", selection: $size) { Text("Small").tag(0.75); Text("Medium").tag(1.0); Text("Large").tag(1.5) }.pickerStyle(.segmented).labelsHidden().fixedSize()
                }
            }
            RowGroup(title: "On the desktop", footnote: "Drag to move it. Click to say hello, double-click to make it happy, right-click for the menu.") {
                Row(title: "Show the dragon") {
                    Toggle("Show the dragon", isOn: Binding(get: { model.companionVisible }, set: { _ in model.toggleCompanion() })).toggleStyle(.switch).labelsHidden()
                }
                Row(title: "Stay above windows", detail: "When off, it sits on the desktop behind your windows.") { Toggle("Stay above windows", isOn: $onTop).toggleStyle(.switch).labelsHidden() }
                Row(title: "Small movements", detail: "Breathing, hops and glances. Always off when macOS is set to reduce motion.", last: true) { Toggle("Small movements", isOn: $lively).toggleStyle(.switch).labelsHidden() }
            }
        }
        .onChange(of: [size, lively ? 1 : 0, onTop ? 1 : 0]) { model.applyDragon() }
        .onChange(of: effect) { model.applyDragon() }
    }

    private func effectNote(_ p: DragonProgress) -> String? {
        DragonEffect.allCases.first { !p.has($0) }.map { "\($0.title) unlocks at \($0.sessions) sessions." }
    }
}

private struct LookTile: View {
    let look: DragonLook
    let chosen: Bool
    let unlocked: Bool
    let pick: () -> Void

    var body: some View {
        Button(action: pick) {
            VStack(spacing: 6) {
                if let image = DragonArt.image("idle", look: look) {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFit().frame(height: 62)
                        .saturation(unlocked ? 1 : 0).opacity(unlocked ? 1 : 0.3)
                }
                Text(look.title).font(.system(size: 12, weight: .medium))
                Text(unlocked ? (chosen ? "Wearing" : " ") : "\(look.sessions) sessions").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(.vertical, 12).frame(maxWidth: .infinity)
            .background(Design.fill, in: RoundedRectangle(cornerRadius: Design.radius))
            .overlay(RoundedRectangle(cornerRadius: Design.radius).strokeBorder(chosen ? Design.ember : Design.hairline, lineWidth: chosen ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!unlocked)
        .accessibilityLabel(unlocked ? look.title : "\(look.title), unlocks at \(look.sessions) sessions")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}
