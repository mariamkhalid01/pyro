import Charts
import SwiftUI
import PyroCore

struct FocusView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Prefs.Key.focusMinutes) private var focusMinutes = 25
    @State private var label = ""

    private var focus: FocusController { model.focus }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                stage
                FocusHistoryView().padding(.horizontal, Design.gutter).frame(maxWidth: 980, alignment: .leading)
            }
            .padding(.bottom, 40)
        }
    }

    /// The dragon settles down with a book inside the ring, and the fire walks round it as time passes.
    private var stage: some View {
        let look = Lair.shared.dragon, c = LairColours.of(look)
        return ZStack {
            LairScene(look: look, ledge: 0.2, moon: UnitPoint(x: 0.27, y: 0.5))
            Motes(look: look).opacity(focus.isActive && !focus.isPaused ? 1 : 0.35)
            // The ring gives way first when the window is small.
            ViewThatFits(in: .horizontal) {
                row(ring: 290, gap: 44, controls: 320, look: look)
                row(ring: 210, gap: 28, controls: 290, look: look)
            }
            .frame(maxWidth: 900)
        }
        .foregroundStyle(Color(nsColor: c.text))
        .environment(\.colorScheme, .dark)
        .frame(height: 400)
        .clipped()
    }

    private func row(ring: CGFloat, gap: CGFloat, controls width: CGFloat, look: DragonLook) -> some View {
        HStack(alignment: .center, spacing: gap) {
            FocusRing(fraction: focus.isActive ? focus.fractionRemaining : 1,
                      time: focus.isActive ? focus.display : FocusController.clock(Double(focusMinutes) * 60),
                      caption: caption, look: look, pose: focus.isActive && focus.phase != .focus ? "sleeping" : focus.isActive ? "reading" : "idle", dimmed: focus.isPaused, length: focus.engine.session?.duration)
                .frame(width: 290, height: 290).scaleEffect(ring / 290).frame(width: ring, height: ring)
            controls.frame(width: width, alignment: .leading)
        }
        .padding(.horizontal, ring < 290 ? 24 : Design.gutter).padding(.top, 20)
    }

    private var caption: String {
        guard focus.isActive else { return "Ready" }
        return focus.isPaused ? "Paused" : focus.phase.title
    }

    @ViewBuilder private var controls: some View {
        if focus.isActive {
            VStack(alignment: .leading, spacing: 20) {
                Text(focus.label.isEmpty ? (focus.phase == .focus ? "Stay with it" : "Step away for a bit") : focus.label)
                    .font(Design.title(30)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button(focus.isPaused ? "Resume" : "Pause") { focus.togglePause() }.buttonStyle(.ember).keyboardShortcut(.space, modifiers: [])
                    Button("Add 5 min") { focus.extend(minutes: 5) }
                    Button("End") { focus.cancel() }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 20) {
                Text("One thing at a time").font(Design.title(30)).accessibilityAddTraits(.isHeader)
                TextField("What are you working on?", text: $label, prompt: Text("What are you working on? (optional)")).field().onSubmit(start)
                HStack(spacing: 6) {
                    ForEach([15, 25, 45, 60, 90], id: \.self) { m in
                        Button("\(m)") { focusMinutes = m }.buttonStyle(LengthButton(on: m == focusMinutes))
                            .accessibilityLabel("\(m) minutes").accessibilityAddTraits(m == focusMinutes ? .isSelected : [])
                    }
                    Stepper("\(focusMinutes) min", value: $focusMinutes, in: 1...180).font(.system(size: 13)).monospacedDigit().fixedSize().padding(.leading, 6)
                }
                HStack(spacing: 10) {
                    Button("Start focus", action: start).buttonStyle(.ember)
                    Button(focus.nextBreak == .longRest ? "Long break" : "Take a break") { model.startFocus(focus.nextBreak) }
                }
            }
        }
    }

    private func start() { model.startFocus(.focus, label: label.trimmingCharacters(in: .whitespacesAndNewlines)) }
}

private struct LengthButton: ButtonStyle {
    let on: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).monospacedDigit()
            .frame(width: 34, height: 34)
            .foregroundStyle(on ? Design.ink : Design.text)
            .background(on ? Design.flame : Design.text.opacity(configuration.isPressed ? 0.2 : 0.1), in: Circle())
            .contentShape(Circle())
    }
}

struct FocusRing: View {
    let fraction: Double
    let time: String
    let caption: String
    let look: DragonLook
    let pose: String
    var dimmed = false
    /// Nil when nothing is running. The ring glides when this changes, and otherwise just steps: a second moves it half a pixel,
    /// which is not worth drawing sixty times over.
    var length: TimeInterval?

    var body: some View {
        let c = LairColours.of(look), flame = Color(nsColor: c.flame)
        ZStack {
            Circle().fill(Color(nsColor: c.deep).opacity(0.82))
            Circle().stroke(Color(nsColor: c.text).opacity(0.13), lineWidth: 9).padding(9)
            Circle().trim(from: 0, to: fraction)
                .stroke(flame, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90)).padding(9)
                .opacity(dimmed ? 0.4 : 1)
            // The fire at the end of the fuse.
            GeometryReader { g in
                Image(systemName: "flame.fill").font(.system(size: 25)).foregroundStyle(flame)
                    .shadow(color: Color(nsColor: c.deep), radius: 0, x: 0, y: 0)
                    .background(Circle().fill(Color(nsColor: c.deep)).frame(width: 38, height: 38))
                    .position(x: g.size.width / 2, y: 9)
                    .rotationEffect(.degrees(360 * fraction), anchor: .center)
                    .opacity(dimmed || fraction > 0.995 ? 0 : 1)
            }
            VStack(spacing: 0) {
                DragonImage(name: pose, look: look).frame(height: 92)
                Text(time).font(.system(size: 52, weight: .semibold)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
                Text(caption).font(.system(size: 13)).foregroundStyle(Color(nsColor: c.soft))
            }
            .padding(40)
        }
        .animation(.easeInOut(duration: 0.7), value: length)
        .accessibilityElement(children: .combine)
    }
}

struct FocusHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let stats = model.focus.stats
        let now = model.focus.now
        VStack(alignment: .leading, spacing: 30) {
            HStack(spacing: 44) {
                Figure(value: stats.seconds(on: now).hoursMinutes, label: "Focused today")
                Figure(value: "\(stats.completed(on: now))", label: "Sessions today")
                Figure(value: "\(stats.streak(at: now))", label: "Day streak")
                Figure(value: stats.totalSeconds.hoursMinutes, label: "All time")
            }
            if !model.focus.records.isEmpty {
                FocusChart(days: stats.lastDays(14, from: now))
                RowGroup(title: "Recent sessions") {
                    let recent = Array(model.focus.records.suffix(8).reversed())
                    ForEach(recent) { r in
                        Row(symbol: r.phase == .focus ? "flame" : "cup.and.saucer",
                            tint: r.completed ? Design.accent : Design.soft,
                            title: r.label.isEmpty ? r.phase.title : r.label,
                            detail: r.startedAt.formatted(date: .abbreviated, time: .shortened),
                            last: r.id == recent.last?.id) {
                            Text(r.completed ? r.activeSeconds.hoursMinutes : "\(r.activeSeconds.hoursMinutes), ended early")
                                .font(.system(size: 12)).foregroundStyle(Design.soft).monospacedDigit()
                        }
                    }
                }
            }
        }
    }
}

/// Minutes focused on each of the last 14 days.
private struct FocusChart: View {
    let days: [FocusDay]
    @State private var hovered: Date?

    var body: some View {
        let hit = days.first { d in hovered.map { Calendar.current.isDate($0, inSameDayAs: d.day) } ?? false }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Heading("Last 14 days")
                Spacer()
                if let hit {
                    Text("\(hit.day.formatted(.dateTime.weekday().day().month())): \(hit.seconds.hoursMinutes), \(hit.completed.counted("session"))").font(.system(size: 12)).monospacedDigit()
                }
            }
            Chart(days) { d in
                BarMark(x: .value("Day", d.day, unit: .day), y: .value("Minutes", d.seconds / 60), width: .ratio(0.6))
                    .foregroundStyle(Design.accent.opacity(hit == nil || hit?.id == d.id ? 1 : 0.45))
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                    .accessibilityLabel(d.day.formatted(date: .abbreviated, time: .omitted))
                    .accessibilityValue(d.seconds.hoursMinutes)
            }
            .chartYScale(domain: 0...max(30, (days.map(\.seconds).max() ?? 0) / 60 * 1.1))
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine().foregroundStyle(Design.hairline)
                    AxisValueLabel { if let m = v.as(Double.self) { Text("\(Int(m)) min").font(.system(size: 10)).foregroundStyle(Design.soft) } }
                }
            }
            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { _ in AxisValueLabel(format: .dateTime.day().month(.abbreviated), centered: true).font(.system(size: 10)) } }
            .chartOverlay { proxy in
                Rectangle().fill(.clear).contentShape(Rectangle()).onContinuousHover { phase in
                    if case .active(let at) = phase { hovered = proxy.value(atX: at.x, as: Date.self) } else { hovered = nil }
                }
            }
            .frame(height: 130)
        }
    }
}
