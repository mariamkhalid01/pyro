import Darwin
import SwiftUI
import PyroCore

struct PortsView: View {
    @State private var scan = Scan<[ListeningPort]>()

    var body: some View {
        Page(title: "Open ports", subtitle: "Your programs that are waiting for network connections. Handy when a port is already in use.") {
            Button("Refresh", action: load).disabled(scan.isRunning)
        } content: {
            switch scan.state {
            case .done(let ports) where ports.isEmpty: Text("Nothing of yours is listening.").foregroundStyle(Design.soft)
            case .done(let ports):
                RowGroup(footnote: "Programs run by other users of this Mac are not listed.") {
                    ForEach(ports) { p in
                        Row(symbol: p.open ? "network" : "desktopcomputer", title: "\(p.port.formatted(.number.grouping(.never)))  \(p.process)", detail: (p.system ? "Part of macOS. " : "") + (p.open ? "Other devices on your network may be able to connect" : "Only this Mac can connect"), last: p.id == ports.last?.id) {
                            if !p.system, let url = URL(string: "http://localhost:\(p.port)") { Button("Open") { NSWorkspace.shared.open(url) }.controlSize(.small) }
                            if !p.system { Button("Quit…") { quit(p) }.controlSize(.small) }
                        }
                    }
                }
            case .failed(let why): Text(why).foregroundStyle(Design.soft)
            default: ProgressView().controlSize(.small)
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        scan.run { _ in
            guard let p = Ports.listening() else { throw TextTool.Problem("The list of ports could not be read.") }
            return p
        }
    }

    private func quit(_ p: ListeningPort) {
        guard Dialog.confirm("Quit \(p.process)?", "Pyro will ask it to close. Anything it has not saved may be lost.", action: "Quit it", destructive: true) else { return }
        // Process numbers get reused, so check it is still the same program.
        guard Ports.listening()?.contains(p) == true else { load(); return }
        if kill(p.pid, SIGTERM) != 0 { Dialog.inform("Could not quit \(p.process)", String(cString: strerror(errno))) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { load() }
    }
}
