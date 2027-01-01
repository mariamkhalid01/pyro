import SwiftUI
import PyroCore

struct FocusView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Prefs.Key.focusMinutes) private var focusMinutes = 25
    @State private var label = ""

    private var focus: FocusController { model.focus }

    var body: some View {
        Page(title: "Focus", subtitle: "Work in one stretch, then take a proper break.") {
            HStack(alignment: .center, spacing: 48) {
                FocusRing(fraction: focus.isActive ? focus.fractionRemaining : 1,
                          time: focus.isActive ? focus.display : FocusController.clock(Double(focusMinutes) * 60),
                          caption: caption, dimmed: focus.isPaused)
                    .frame(width: 236, height: 236)
                controls.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            FocusHistoryView()
        }
    }

    private var caption: String {
        guard focus.isActive else { return "Ready" }
        return focus.isPaused ? "Paused" : focus.phase.title
    }

    @ViewBuilder private var controls: some View {
        if focus.isActive {
            VStack(alignment: .leading, spacing: 18) {
                Text(focus.label.isEmpty ? (focus.phase == .focus ? "Stay with it." : "Step away for a bit.") : focus.label)
                    .font(.system(size: 20, weight: .medium))
                HStack(spacing: 10) {
                    Button(focus.isPaused ? "Resume" : "Pause") { focus.togglePause() }.buttonStyle(.ember).keyboardShortcut(.space, modifiers: [])
                    Button("Add 5 min") { focus.extend(minutes: 5) }
                    Button("End session") { focus.cancel() }
                }
                .controlSize(.large)
            }
        } else {
            VStack(alignment: .leading, spacing: 18) {
                TextField("What are you working on? (optional)", text: $label)
                    .textFieldStyle(.roundedBorder).controlSize(.large).frame(maxWidth: 320)
                    .onSubmit(start)
                HStack(spacing: 14) {
                    Picker("Length", selection: $focusMinutes) {
                        ForEach(lengths, id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .pickerStyle(.menu).labelsHidden().frame(width: 96)
                    Stepper("Adjust length", value: $focusMinutes, in: 1...180).labelsHidden()
                }
                HStack(spacing: 10) {
                    Button("Start focus", action: start).buttonStyle(.ember)
                    Button(focus.nextBreak == .longRest ? "Take a long break" : "Take a break") { model.startFocus(focus.nextBreak) }.controlSize(.large)
                }
            }
        }
    }

    private var lengths: [Int] { Array(Set([15, 25, 45, 50, 60, 90, focusMinutes])).sorted() }
    private func start() { model.startFocus(.focus, label: label.trimmingCharacters(in: .whitespacesAndNewlines)) }
}

struct FocusRing: View {
    let fraction: Double
    let time: String
    let caption: String
    var dimmed = false

    var body: some View {
        ZStack {
            Circle().stroke(Design.fill, lineWidth: 10)
            Circle().trim(from: 0, to: fraction)
                .stroke(Design.ember, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(dimmed ? 0.4 : 1)
                .animation(.linear(duration: 0.9), value: fraction)
            VStack(spacing: 4) {
                Text(time).font(.system(size: 50, weight: .light)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
                Text(caption).font(.system(size: 13)).foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .padding(5)
        .accessibilityElement(children: .combine)
    }
}

struct FocusHistoryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let stats = model.focus.stats
        let now = model.focus.now
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 44) {
                Figure(value: stats.seconds(on: now).hoursMinutes, label: "Focused today")
                Figure(value: "\(stats.completed(on: now))", label: "Sessions today")
                Figure(value: "\(stats.streak(at: now))", label: "Day streak")
                Figure(value: stats.totalSeconds.hoursMinutes, label: "All time")
            }
            if !model.focus.records.isEmpty {
                RowGroup(title: "Recent sessions") {
                    let recent = Array(model.focus.records.suffix(8).reversed())
                    ForEach(recent) { r in
                        Row(symbol: r.phase == .focus ? "flame" : "cup.and.saucer",
                            tint: r.completed ? Design.ember : .secondary,
                            title: r.label.isEmpty ? r.phase.title : r.label,
                            detail: r.startedAt.formatted(date: .abbreviated, time: .shortened),
                            last: r.id == recent.last?.id) {
                            Text(r.completed ? r.activeSeconds.hoursMinutes : "\(r.activeSeconds.hoursMinutes), ended early")
                                .font(.system(size: 12)).foregroundStyle(.secondary).monospacedDigit()
                        }
                    }
                }
            }
        }
    }
}
