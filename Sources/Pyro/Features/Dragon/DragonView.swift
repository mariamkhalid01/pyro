import SwiftUI
import PyroCore

struct DragonView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var still
    @AppStorage(Prefs.Key.dragonName) private var name = "Pyro"
    @AppStorage(Prefs.Key.dragonLook) private var look = DragonLook.ember
    @AppStorage(Prefs.Key.dragonEffect) private var effect = DragonEffect.none
    @AppStorage(Prefs.Key.dragonSize) private var size = 1.0
    @AppStorage(Prefs.Key.dragonLively) private var lively = true
    @AppStorage(Prefs.Key.dragonOnTop) private var onTop = true
    @AppStorage(Prefs.Key.lairFollowsDragon) private var follows = true
    /// Who is on the stage. Looking at a dragon does not put it on duty.
    @State private var shown: DragonLook?
    @State private var hatching: HatchStep?
    @State private var cheers = 0
    @State private var saying: String?

    private enum HatchStep: Comparable { case shaking, cracking, out }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(spacing: 0) { stage; shelf }
                VStack(alignment: .leading, spacing: 32) { treasures; appearance; desktop }
                    .padding(.horizontal, Design.gutter).frame(maxWidth: 980, alignment: .leading)
            }
            .padding(.bottom, 40)
        }
        .onAppear { if shown == nil { shown = model.dragons.waiting.first ?? look } }
        .onChange(of: [size, lively ? 1 : 0, onTop ? 1 : 0, follows ? 1 : 0]) { model.applyDragon() }
        .onChange(of: effect) { model.applyDragon() }
    }

    // MARK: Stage

    private var star: DragonLook { shown ?? look }
    private var progress: DragonProgress { model.dragonProgress }
    private func isEgg(_ l: DragonLook) -> Bool { !progress.has(l) || model.dragons.waiting.contains(l) }

    private var stage: some View {
        let star = self.star, c = LairColours.of(star), egg = isEgg(star) && hatching != .out
        return ZStack {
            LairScene(look: star, ledge: 0.17, moon: UnitPoint(x: 0.7, y: 0.45))
            Motes(look: star)
            HStack(alignment: .center, spacing: 20) {
                words(star, egg: egg).frame(maxWidth: 330, alignment: .leading)
                Spacer(minLength: 0)
                ZStack(alignment: .bottom) {
                    if egg { eggOnStage(star).transition(.identity) }
                    else {
                        LivingDragon(look: star, cheers: cheers).frame(width: 320, height: 258)
                            .overlay { Color.clear.contentShape(Rectangle()).onTapGesture { talk(star) } }
                            .accessibilityElement().accessibilityLabel(star.title).accessibilityAddTraits(.isButton).accessibilityAction { talk(star) }
                            .transition(still ? .opacity : .scale(scale: 0.2, anchor: .bottom).combined(with: .opacity))
                    }
                }
                .frame(width: 330, height: 300, alignment: .bottom).padding(.bottom, 2)
            }
            .padding(.horizontal, Design.gutter).padding(.top, 30)
            if hatching == .out, !still { FlashOut(colour: Color(nsColor: c.flame)) }
        }
        .foregroundStyle(Color(nsColor: c.text))
        .environment(\.colorScheme, .dark)
        .frame(height: 390).clipped()
        .animation(still ? nil : .easeInOut(duration: 0.35), value: star)
    }

    private func words(_ star: DragonLook, egg: Bool) -> some View {
        let c = LairColours.of(star), soft = Color(nsColor: c.soft), ready = model.dragons.waiting.contains(star)
        return VStack(alignment: .leading, spacing: 8) {
            if egg {
                Text(ready ? "It is moving" : "\(star.title)’s egg").font(Design.title(42)).accessibilityAddTraits(.isHeader)
                Text(star.eggHint).font(.system(size: 15)).foregroundStyle(soft)
                if ready {
                    Button("Hatch the egg") { hatch(star) }.buttonStyle(FireButton(look: star)).disabled(hatching != nil).padding(.top, 12)
                } else {
                    FireBar(fraction: progress.growth(star), look: star).frame(maxWidth: 260).padding(.top, 14)
                    Text("\(progress.remaining(star).counted("more focus session", "more focus sessions")) until it hatches").font(.system(size: 13))
                    if star != progress.nextDragon { Text("\(progress.nextDragon?.title ?? "")’s comes first.").font(.system(size: 13)).foregroundStyle(soft) }
                }
            } else {
                Text(star.title).font(Design.title(48)).accessibilityAddTraits(.isHeader)
                Text(star.epithet).font(.system(size: 15, weight: .medium)).foregroundStyle(Color(nsColor: c.flame))
                Text(saying.map { "“\($0)”" } ?? star.story).font(.system(size: 14)).foregroundStyle(soft).lineSpacing(3)
                    .frame(minHeight: 62, alignment: .topLeading).fixedSize(horizontal: false, vertical: true).contentTransition(.opacity)
                Group {
                    if star == look {
                        let duty = Label("On duty", systemImage: "checkmark").font(.system(size: 13, weight: .semibold)).fixedSize()
                        let call = Button("Call to the desktop") { model.summon() }.fixedSize()
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 12) { duty.frame(height: 32); call }
                            VStack(alignment: .leading, spacing: 10) { duty; call }
                        }
                    } else {
                        Button("Put \(star.title) on duty") { adopt(star) }.buttonStyle(FireButton(look: star))
                    }
                }
                .padding(.top, 8)
            }
        }
    }

    private func eggOnStage(_ l: DragonLook) -> some View {
        let ready = model.dragons.waiting.contains(l)
        return TimelineView(.animation(minimumInterval: 1 / 30, paused: still || !ready)) { time in
            let t = time.date.timeIntervalSinceReferenceDate
            // A short wobble every couple of seconds while it waits, and a proper fight once you help.
            let waiting = max(0, sin(t * 1.3)) > 0.85 ? sin(t * 34) * 2.5 : 0
            EggView(look: l, growth: hatching == .cracking ? 1 : ready ? 0.8 : progress.growth(l))
                .rotationEffect(.degrees(still || !ready ? 0 : hatching == nil ? waiting : sin(t * 42) * (hatching == .cracking ? 8 : 4.5)), anchor: .bottom)
                .frame(height: 190)
        }
        .padding(.bottom, 26).frame(maxWidth: .infinity)
        .accessibilityLabel("\(l.title)’s egg")
    }

    private func hatch(_ l: DragonLook) {
        Task {
            if !still {
                hatching = .shaking; try? await Task.sleep(for: .seconds(1.1))
                hatching = .cracking; try? await Task.sleep(for: .seconds(0.9))
            }
            if Prefs.focusSound { NSSound(named: "Glass")?.play() }
            withAnimation(still ? .easeOut(duration: 0.3) : .spring(response: 0.5, dampingFraction: 0.58)) { hatching = .out; saying = l.hatchLine }
            model.dragons.meet(l)
            try? await Task.sleep(for: .seconds(0.5)); cheers += 1
            try? await Task.sleep(for: .seconds(1)); hatching = nil
        }
    }

    private func adopt(_ l: DragonLook) { look = l; model.applyDragon(); talk(l) }
    private func talk(_ l: DragonLook) { cheers += 1; withAnimation(.easeOut(duration: 0.2)) { saying = l.sayings.filter { $0 != saying }.randomElement() } }

    // MARK: Shelf

    private var shelf: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(DragonLook.allCases) { l in
                ShelfPlace(look: l, egg: isEgg(l), growth: progress.growth(l), ready: model.dragons.waiting.contains(l), chosen: l == star, onDuty: l == look, caption: caption(l)) {
                    guard hatching == nil else { return }
                    saying = nil; shown = l
                }
            }
        }
        .padding(.horizontal, Design.gutter - 12).padding(.vertical, 14)
        .background(Design.deep)
    }

    private func caption(_ l: DragonLook) -> String {
        if model.dragons.waiting.contains(l) { return "Ready to hatch" }
        if !progress.has(l) { return l.sessions.counted("session") }
        return l == look ? "On duty" : "Home"
    }

    // MARK: Below the shelf

    private var treasures: some View {
        let mine = model.treasures
        return VStack(alignment: .leading, spacing: 14) {
            HStack { Heading("Treasure"); Spacer(); Text("\(mine.count) of \(Treasure.allCases.count) found").font(.system(size: 12)).foregroundStyle(Design.soft) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 20, alignment: .leading)], alignment: .leading, spacing: 16) {
                ForEach(Treasure.allCases) { t in
                    HStack(spacing: 12) {
                        Coin(symbol: t.symbol, found: mine.contains(t))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(t.title).font(.system(size: 13, weight: .medium)).foregroundStyle(mine.contains(t) ? Design.text : Design.soft)
                            Text(t.detail).font(.system(size: 11.5)).foregroundStyle(Design.soft).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine).accessibilityValue(mine.contains(t) ? "Found" : "Not found yet")
                }
            }
        }
    }

    private var appearance: some View {
        RowGroup(title: "Appearance") {
            Row(title: "Name", detail: "What you call whoever is on duty.") { TextField("Name", text: $name).field().frame(width: 180) }
            Row(title: "Effect", detail: DragonEffect.allCases.first { !progress.has($0) }.map { "\($0.title) arrives after \($0.sessions) sessions." }) {
                Picker("Effect", selection: $effect) { ForEach(DragonEffect.allCases.filter(progress.has)) { Text($0.title).tag($0) } }.labelsHidden().fixedSize()
            }
            Row(title: "Dress the app to match", detail: "Pyro takes on the colours of the dragon on duty.", last: true) { Toggle("Dress the app to match", isOn: $follows).toggleStyle(.fire).labelsHidden() }
        }
    }

    private var desktop: some View {
        RowGroup(title: "On the desktop", footnote: "Drag to move it. Click to say hello, double-click to make it happy, right-click for the menu.") {
            Row(title: "Show the dragon") {
                Toggle("Show the dragon", isOn: Binding(get: { model.companionVisible }, set: { _ in model.toggleCompanion() })).toggleStyle(.fire).labelsHidden()
            }
            Row(title: "Size") {
                Picker("Size", selection: $size) { Text("Small").tag(0.75); Text("Medium").tag(1.0); Text("Large").tag(1.5) }.pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            Row(title: "Stay above windows", detail: "When off, it sits on the desktop behind your windows.") { Toggle("Stay above windows", isOn: $onTop).toggleStyle(.fire).labelsHidden() }
            Row(title: "Small movements", detail: "Breathing, hops and glances. Always off when macOS is set to reduce motion.", last: true) { Toggle("Small movements", isOn: $lively).toggleStyle(.fire).labelsHidden() }
        }
    }
}

extension Treasure {
    var symbol: String {
        switch self {
        case .firstFlame: "flame.fill"; case .earlyWings: "sunrise.fill"; case .nightWatch: "moon.stars.fill"; case .deepDive: "hourglass"
        case .fullHoard: "circle.grid.2x2.fill"; case .steadyFire: "calendar"; case .tenHours: "clock.fill"; case .cleanCave: "sparkles"
        }
    }
}

/// A gold coin, or the hollow where one belongs.
private struct Coin: View {
    let symbol: String
    let found: Bool
    var body: some View {
        ZStack {
            if found {
                Circle().fill(Color(nsColor: NSColor(hex: 0x9A5D12))).offset(y: 2)
                Circle().fill(Color(nsColor: NSColor(hex: 0xF4BE4B)))
                Circle().strokeBorder(Color(nsColor: NSColor(hex: 0xC8842A)), lineWidth: 2.5)
            } else { Circle().strokeBorder(Design.soft.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])) }
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(found ? Color(nsColor: NSColor(hex: 0x6B3A06)) : Design.soft.opacity(0.6))
        }
        .frame(width: 42, height: 42)
    }
}

private struct ShelfPlace: View {
    let look: DragonLook
    let egg: Bool
    let growth: Double
    let ready: Bool
    let chosen: Bool
    let onDuty: Bool
    let caption: String
    let pick: () -> Void
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        Button(action: pick) {
            VStack(spacing: 5) {
                Group {
                    if egg { EggView(look: look, growth: growth).frame(height: 54).rotationEffect(.degrees(hovering && !still ? 7 : 0), anchor: .bottom) }
                    else { DragonImage(name: "idle", look: look).frame(height: 66).scaleEffect(hovering && !still ? 1.06 : 1, anchor: .bottom) }
                }
                .frame(height: 68, alignment: .bottom)
                Text(look.title).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Design.text)
                Text(caption).font(.system(size: 11)).foregroundStyle(ready || onDuty ? Design.accent : Design.soft).lineLimit(1)
            }
            .padding(.vertical, 10).frame(maxWidth: .infinity)
            .background(chosen ? Design.lift : .clear, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.spring(response: 0.28, dampingFraction: 0.45), value: hovering)
        .accessibilityLabel(egg ? "\(look.title)’s egg, \(caption)" : "\(look.title), \(caption)")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

private struct FireBar: View {
    let fraction: Double
    let look: DragonLook
    var body: some View {
        let c = LairColours.of(look)
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(nsColor: c.text).opacity(0.16))
                Capsule().fill(Color(nsColor: c.flame)).frame(width: max(fraction > 0 ? 8 : 0, g.size.width * fraction))
            }
        }
        .frame(height: 8).accessibilityHidden(true)
    }
}

/// One wash of light as the shell breaks.
private struct FlashOut: View {
    let colour: Color
    @State private var gone = false
    var body: some View {
        colour.opacity(gone ? 0 : 0.85).allowsHitTesting(false).onAppear { withAnimation(.easeOut(duration: 0.7)) { gone = true } }
    }
}
