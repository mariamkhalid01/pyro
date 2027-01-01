import Foundation
import Testing
@testable import PyroCore

@Suite struct MonitorTests {
    @Test func cpuSharesAddUp() {
        let u = SystemSampler.usage(user: 20, system: 10, idle: 60, nice: 10)
        #expect(abs(u.user - 0.3) < 1e-9 && abs(u.system - 0.1) < 1e-9)
        #expect(SystemSampler.usage(user: 0, system: 0, idle: 0, nice: 0).total == 0)
    }

    @Test func networkRateIgnoresCounterResets() {
        let r = SystemSampler.rate(seconds: 2, received: (1000, 5000), sent: (900, 100))
        #expect(r.received == 2000 && r.sent == 0)
    }

    @Test func liveReadingsArePlausible() {
        let m = SystemSampler.memory()
        #expect(m.total == Int64(ProcessInfo.processInfo.physicalMemory))
        #expect(m.used > 0 && m.used <= m.total)
        #expect(SystemSampler.networkTotals() != nil)
        #expect(SystemSampler.uptime > 0)
    }

    @Test func measuresABusyProcess() {
        let s = ProcessSampler()
        _ = s.sample()
        let end = Date().addingTimeInterval(0.4); var x = 0.0
        while Date() < end { x += sin(x + 1) }
        let me = s.sample().first { $0.pid == getpid() }
        #expect(x != 0.123)
        // One thread was spinning throughout. Other tests share the process, so only the floor is firm.
        #expect((me?.cpu ?? 0) > 0.4)
        #expect((me?.memory ?? 0) > 1_000_000)
    }

    @Test func parsesPsAndGroupsHelpers() {
        let p = ProcessSampler.parse("    1   0.5  2048 launchd\n  88 12,0 1024 Some Name\nrubbish")
        #expect(p.map(\.name) == ["launchd", "Some Name"])
        #expect(p[1].cpu == 0.12 && p[0].memory == 2_097_152)
        func proc(_ id: Int32, _ path: String) -> ProcessUsage { .init(pid: id, name: "", path: path, cpu: 0.5, memory: 10, ownedByUser: true) }
        let apps = ProcessSampler.apps([proc(1, "/Applications/A.app/Contents/MacOS/A"), proc(2, "/Applications/A.app/Contents/Frameworks/H.app/Contents/MacOS/H"), proc(3, "/usr/bin/x")])
        #expect(apps.count == 1 && apps[0].name == "A" && apps[0].processes == 2 && apps[0].cpu == 1)
    }
}
