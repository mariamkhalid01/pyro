import SwiftUI
import PyroCore

struct DragonView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var still
    @AppStorage(Prefs.Key.dragonName) private var name = "Pyro"
    @AppStorage(Prefs.Key.dragonEffect) private var effect = DragonEffect.none
    @AppStorage(Prefs.Key.dragonSize) private var size = 1.0
    @AppStorage(Prefs.Key.dragonLively) private var lively = true
    @AppStorage(Prefs.Key.dragonOnTop) private var onTop = true
    /// An accessory you asked about that has not been earned yet.
    @State private var asked: Accessory?
    @State private var cheers = 0
    @State private var saying: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(spacing: 0) { stage; wardrobe }
                VStack(alignment: .leading, spacing: 32) { treasures; appearance; desktop }
                    .padding(.horizontal, Design.gutter).frame(maxWidth: 980, alignment: .leading)
            }
            .padding(.bottom, 40)
        }
        // Things stay marked as new until you leave, so you can see which ones they were.
        .onDisappear { model.dragons.seeAll() }
        .onChange(of: [size, lively ? 1 : 0, onTop ? 1 : 0]) { model.applyDragon() }
        .onChange(of: effect) { model.applyDragon() }
    }

    private var progress: DragonProgress { model.dragonProgress }
    private var worn: Set<Accessory> { model.dragons.worn }

    // MARK: Stage

    private var stage: some View {
        ZStack {
            LairScene(ledge: 0.17, moon: UnitPoint(x: 0.7, y: 0.45))
            Motes()
            HStack(alignment: .center, spacing: 20) {
                words.frame(maxWidth: 330, alignment: .leading)
                Spacer(minLength: 0)
                LivingDragon(cheers: cheers).frame(width: 320, height: 258)
                    .overlay { Color.clear.contentShape(Rectangle()).onTapGesture(perform: talk) }
                    .accessibilityElement().accessibilityLabel(model.dragonName).accessibilityValue(wearing).accessibilityAddTraits(.isButton).accessibilityAction { talk() }
                    .frame(width: 330, height: 300, alignment: .bottom).padding(.bottom, 2)
            }
            .padding(.horizontal, Design.gutter).padding(.top, 30)
        }
        .foregroundStyle(Color(nsColor: LairColours.pyro.text))
        .environment(\.colorScheme, .dark)
        .frame(height: 390).clipped()
        .animation(still ? nil : .easeInOut(duration: 0.25), value: asked)
    }

    private var words: some View {
        let c = LairColours.pyro, soft = Color(nsColor: c.soft)
        return VStack(alignment: .leading, spacing: 8) {
            Text(asked?.title ?? model.dragonName).font(Design.title(asked == nil ? 48 : 40)).lineLimit(2).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
            if asked == nil { Text(wearing).font(.system(size: 15, weight: .medium)).foregroundStyle(Color(nsColor: c.flame)).fixedSize(horizontal: false, vertical: true) }
            Text(asked?.detail ?? saying.map { "“\($0)”" } ?? "He earns things to wear as you finish focus sessions. Pick one to put it on him.")
                .font(.system(size: 14)).foregroundStyle(soft).lineSpacing(3)
                .frame(minHeight: 44, alignment: .topLeading).fixedSize(horizontal: false, vertical: true).contentTransition(.opacity)
            if let goal = asked ?? progress.next {
                FireBar(fraction: progress.nearness(goal)).frame(maxWidth: 260).padding(.top, 8)
                Text("\(progress.remaining(goal).counted("more focus session", "more focus sessions")) \(asked == nil ? "to the \(goal.title.lowercased())" : "to earn this")").font(.system(size: 13))
            } else { Text("He has earned every accessory there is.").font(.system(size: 13)).padding(.top, 8) }
            Button("Call to the desktop") { model.summon() }.padding(.top, 8)
        }
    }

    /// "Wearing the bow tie and the golden crown."
    private var wearing: String {
        let on = Accessory.Place.allCases.compactMap { place in worn.first { $0.place == place } }.map { "the \($0.title.lowercased())" }
        return on.isEmpty ? model.dragonMood.line : "Wearing \(on.formatted(.list(type: .and)))."
    }

    private func talk() { asked = nil; cheers += 1; withAnimation(.easeOut(duration: 0.2)) { saying = PyroVoice.sayings.filter { $0 != saying }.randomElement() } }

    // MARK: Wardrobe

    private var wardrobe: some View {
        let all = Accessory.allCases, half = all.count / 2
        // One row, or two when the window is narrow.
        return ViewThatFits(in: .horizontal) {
            row(all)
            VStack(spacing: 4) { row(Array(all.prefix(half))); row(Array(all.dropFirst(half))) }
        }
        .padding(.horizontal, Design.gutter - 12).padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(Design.deep)
    }

    private func row(_ items: [Accessory]) -> some View {
        HStack(alignment: .top, spacing: 4) {
            ForEach(items) { item in
                Hook(item: item, earned: progress.has(item), worn: worn.contains(item), asked: asked == item, caption: caption(item), new: model.dragons.new.contains(item)) { pick(item) }
                    .frame(minWidth: 86, maxWidth: .infinity)
            }
        }
    }

    private func caption(_ item: Accessory) -> String {
        if worn.contains(item) { return "Wearing" }
        if !progress.has(item) { return item.sessions.counted("session") }
        return model.dragons.new.contains(item) ? "New" : "Earned"
    }

    private func pick(_ item: Accessory) {
        guard progress.has(item) else { asked = asked == item ? nil : item; return }
        asked = nil
        if worn.contains(item) { model.takeOff(item); saying = nil; return }
        model.wear(item); cheers += 1
        withAnimation(.easeOut(duration: 0.2)) { saying = item.line }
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
            Row(title: "Name", detail: "What you call your dragon.") { TextField("Name", text: $name).field().frame(width: 180) }
            Row(title: "Effect", detail: DragonEffect.allCases.first { !progress.has($0) }.map { "\($0.title) arrives after \($0.sessions) sessions." }, last: true) {
                Picker("Effect", selection: $effect) { ForEach(DragonEffect.allCases.filter(progress.has)) { Text($0.title).tag($0) } }.labelsHidden().fixedSize()
            }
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

/// One place on the wardrobe shelf. What has not been earned yet is only an outline.
private struct Hook: View {
    let item: Accessory
    let earned: Bool
    let worn: Bool
    let asked: Bool
    let caption: String
    let new: Bool
    let pick: () -> Void
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        Button(action: pick) {
            VStack(spacing: 4) {
                AccessoryImage(item: item, earned: earned).frame(height: 60).scaleEffect(hovering && !still ? 1.08 : 1)
                Text(item.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(earned ? Design.text : Design.soft)
                    .multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
                Text(caption).font(.system(size: 11)).foregroundStyle(worn || new ? Design.accent : Design.soft).lineLimit(1)
            }
            .padding(.vertical, 10).padding(.horizontal, 4).frame(maxWidth: .infinity)
            .background(worn || asked ? Design.lift : .clear, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.spring(response: 0.28, dampingFraction: 0.45), value: hovering)
        .help(earned ? (worn ? "Take it off" : "Put it on") : item.detail)
        .accessibilityLabel("\(item.title), \(caption)")
        .accessibilityHint(earned ? (worn ? "Takes it off" : "Puts it on") : "Says how to earn it")
        .accessibilityAddTraits(worn ? .isSelected : [])
    }
}

/// An accessory by itself, or its outline while it is still to be earned.
struct AccessoryImage: View {
    let item: Accessory
    let earned: Bool
    var body: some View {
        if let image = DragonArt.item(item) {
            Image(nsImage: image).renderingMode(earned ? .original : .template).resizable().interpolation(.high).scaledToFit()
                .foregroundStyle(Design.soft.opacity(0.4))
        }
    }
}

private struct FireBar: View {
    let fraction: Double
    var body: some View {
        let c = LairColours.pyro
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(nsColor: c.text).opacity(0.16))
                Capsule().fill(Color(nsColor: c.flame)).frame(width: max(fraction > 0 ? 8 : 0, g.size.width * fraction))
            }
        }
        .frame(height: 8).accessibilityHidden(true)
    }
}
