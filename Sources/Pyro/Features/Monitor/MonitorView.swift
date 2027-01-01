import AppKit
import Charts
import SwiftUI
import PyroCore

struct MonitorView: View {
    @Environment(AppModel.self) private var model
    @State private var list = 0
    @State private var byMemory = false
    private var monitor: MonitorModel { model.monitor }

    var body: some View {
        Page(title: "System monitor", subtitle: "Live figures from macOS, updated every two seconds while this page is open.") {
            Grid(alignment: .topLeading, horizontalSpacing: 40, verticalSpacing: 30) {
                GridRow { cpu; memory }
                GridRow { network; battery }
            }
            processes
        }
        .onAppear { monitor.watch("page", processes: true) }
        .onDisappear { monitor.unwatch("page") }
    }

    private var cpu: some View {
        let c = monitor.latest?.cpu
        return Metric(title: "Processor", value: c.map { percent($0.total) } ?? "–", detail: c.map { "\(percent($0.user)) apps, \(percent($0.system)) system" } ?? "Measuring") {
            LiveChart(samples: monitor.samples, series: [("Processor", Design.accent, { $0.cpu.total * 100 })], top: 100) { "\(Int($0.rounded()))%" }
        }
    }

    private var memory: some View {
        let m = monitor.latest?.memory
        return Metric(title: "Memory", value: m.map { "\($0.used.memory) of \($0.total.memory)" } ?? "–",
                      detail: m.map { "Pressure \(pressure($0.pressure)) · \($0.cached.memory) cached · \($0.swap.memory) swap" } ?? "Measuring",
                      warning: m.map { $0.pressure != .normal } ?? false) {
            LiveChart(samples: monitor.samples, series: [("Used", Design.accent, { $0.memory.fraction * 100 })], top: 100) { "\(Int($0.rounded()))%" }
        }
    }

    private var network: some View {
        let n = monitor.latest?.network
        return Metric(title: "Network", value: n.map { rate($0.received + $0.sent) } ?? "–", detail: n.map { "\(rate($0.received)) down, \(rate($0.sent)) up" } ?? "Measuring") {
            LiveChart(samples: monitor.samples, series: [("Down", Design.second, { $0.network.received }), ("Up", Design.accent, { $0.network.sent })], top: nil, format: rate)
        }
    }

    private var battery: some View {
        VStack(alignment: .leading, spacing: 30) {
            if let b = monitor.battery {
                Metric(title: "Battery", value: "\(b.percent)%", detail: batteryDetail(b)) { ShareBar(fraction: Double(b.percent) / 100, height: 8) }
            }
            if let s = monitor.space {
                Metric(title: "Startup disk", value: "\(s.available.bytes) free", detail: "\(s.used.bytes) used of \(s.total.bytes)") { ShareBar(fraction: s.usedFraction, height: 8) }
            }
        }
    }

    private var processes: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker("Show", selection: $list) { Text("Apps").tag(0); Text("Background processes").tag(1) }.pickerStyle(.segmented).labelsHidden().fixedSize()
                Spacer()
                Picker("Sort by", selection: $byMemory) { Text("Processor").tag(false); Text("Memory").tag(true) }.fixedSize()
            }
            let rows = self.rows
            RowGroup(footnote: list == 0
                     ? "Each app includes its helpers. 100% is one processor core. Memory counts compressed and swapped pages too."
                     : "Figures for processes owned by macOS come from a slower-moving average.") {
                ForEach(rows) { r in
                    HStack(spacing: 12) {
                        if let path = r.icon { Image(nsImage: NSWorkspace.shared.icon(forFile: path)).resizable().frame(width: 20, height: 20) }
                        else { Image(systemName: "gearshape").foregroundStyle(Design.soft).frame(width: 20) }
                        Text(r.name).lineLimit(1)
                        if r.count > 1 { Text("\(r.count) processes").font(.system(size: 11)).foregroundStyle(Design.soft) }
                        Spacer()
                        Text(percent(r.cpu)).frame(width: 64, alignment: .trailing)
                        Text(r.memory.memory).foregroundStyle(Design.soft).frame(width: 84, alignment: .trailing)
                        Menu {
                            if let path = r.icon { Button("Quit \(r.name)…") { quit(path, r.name) }; Button("Show in Finder") { Finder.reveal(path) } }
                            else if !r.path.isEmpty { Button("Show in Finder") { Finder.reveal(r.path) } }
                        } label: { Image(systemName: "ellipsis") }
                            .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 22)
                            .disabled(r.icon == nil && r.path.isEmpty).accessibilityLabel("Actions for \(r.name)")
                    }
                    .font(.system(size: 13)).monospacedDigit()
                    .padding(.horizontal, 14).padding(.vertical, 7)
                }
                if rows.isEmpty { Row(title: "Measuring", last: true) { ProgressView().controlSize(.small) } }
            }
        }
    }

    private struct Line: Identifiable { var id: String; var name: String; var icon: String?; var path: String; var cpu: Double; var memory: Int64; var count: Int }

    private var rows: [Line] {
        let all = list == 0
            ? monitor.apps.map { Line(id: $0.path, name: $0.name, icon: $0.path, path: $0.path, cpu: $0.cpu, memory: $0.memory, count: $0.processes) }
            : monitor.processes.filter { $0.appPath == nil }.map { Line(id: "\($0.pid)", name: $0.name, icon: nil, path: $0.path, cpu: $0.cpu, memory: $0.memory, count: 1) }
        return Array(all.sorted { byMemory ? $0.memory > $1.memory : ($0.cpu, $0.memory) > ($1.cpu, $1.memory) }.prefix(12))
    }

    private func quit(_ path: String, _ name: String) {
        guard let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleURL?.path == path }) else {
            Dialog.inform("\(name) cannot be quit from here", "It runs in the background without a normal Quit command."); return
        }
        if Dialog.confirm("Quit \(name)?", "The app will be asked to close, and can still offer to save your work.", action: "Quit") { app.terminate() }
    }

    private func percent(_ v: Double) -> String { v > 0 && v < 0.0095 ? String(format: "%.1f%%", v * 100) : "\(Int((v * 100).rounded()))%" }
    private func rate(_ v: Double) -> String { Int64(v).bytes + "/s" }
    private func pressure(_ p: MemoryUsage.Pressure) -> String { switch p { case .normal: "normal"; case .warning: "high"; case .critical: "critical" } }

    private func batteryDetail(_ b: BatteryInfo) -> String {
        var parts = [b.charging ? "Charging" : b.pluggedIn ? "Plugged in" : "On battery"]
        if let m = b.minutesLeft { parts.append("\(TimeInterval(m * 60).hoursMinutes) \(b.charging ? "to full" : "left")") }
        if let h = b.health { parts.append("\(Int((h * 100).rounded()))% of original capacity") }
        if let c = b.cycles { parts.append(c.counted("cycle")) }
        return parts.joined(separator: " · ")
    }
}

extension Int64 {
    /// Memory is counted in binary units, as in Activity Monitor.
    var memory: String { ByteCountFormatter.string(fromByteCount: self, countStyle: .memory) }
}

private struct Metric<Content: View>: View {
    let title: String
    let value: String
    let detail: String
    var warning = false
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Design.text)
            Text(value).font(.system(size: 24, weight: .medium)).monospacedDigit().lineLimit(1)
            HStack(spacing: 4) {
                if warning { Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Design.warning) }
                Text(detail).foregroundStyle(Design.soft).monospacedDigit().lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            .font(.system(size: 12))
            content.padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The last two minutes of one or two related series on a single axis.
private struct LiveChart: View {
    let samples: [SystemSample]
    let series: [(name: String, color: Color, value: (SystemSample) -> Double)]
    let top: Double?
    let format: (Double) -> String
    @State private var picked: Date?

    var body: some View {
        let end = samples.last?.date ?? Date()
        Chart {
            ForEach(series, id: \.name) { s in
                ForEach(samples, id: \.date) { p in
                    if series.count == 1 {
                        AreaMark(x: .value("Time", p.date), y: .value(s.name, s.value(p))).foregroundStyle(s.color.opacity(0.14))
                    }
                    LineMark(x: .value("Time", p.date), y: .value(s.name, s.value(p)), series: .value("Series", s.name))
                        .foregroundStyle(by: .value("Series", s.name)).lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
            }
            if let hit {
                RuleMark(x: .value("Time", hit.date)).foregroundStyle(.secondary.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Int(end.timeIntervalSince(hit.date).rounded())) s ago").foregroundStyle(Design.soft)
                            ForEach(series, id: \.name) { s in Text(series.count > 1 ? "\(s.name) \(format(s.value(hit)))" : format(s.value(hit))) }
                        }
                        .font(.system(size: 11)).monospacedDigit().padding(6)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 6))
                    }
            }
        }
        .chartForegroundStyleScale(domain: series.map(\.name), range: series.map(\.color))
        .chartLegend(series.count > 1 ? .visible : .hidden)
        .chartXScale(domain: end.addingTimeInterval(-118)...end)
        .chartYScale(domain: 0...(top ?? max(10_000, (samples.flatMap { p in series.map { $0.value(p) } }.max() ?? 0) * 1.15)))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                AxisGridLine().foregroundStyle(Design.hairline)
                AxisValueLabel { if let d = v.as(Double.self) { Text(format(d)).font(.system(size: 10)).foregroundStyle(Design.soft) } }
            }
        }
        // Hovering reads a value; `chartXSelection` alone would need a click.
        .chartOverlay { proxy in
            Rectangle().fill(.clear).contentShape(Rectangle()).onContinuousHover { phase in
                if case .active(let at) = phase { picked = proxy.value(atX: at.x, as: Date.self) } else { picked = nil }
            }
        }
        .frame(height: 110)
        .accessibilityLabel("\(series.map(\.name).joined(separator: " and ")), last two minutes")
    }

    private var hit: SystemSample? {
        guard let picked else { return nil }
        return samples.min { abs($0.date.timeIntervalSince(picked)) < abs($1.date.timeIntervalSince(picked)) }
    }
}
