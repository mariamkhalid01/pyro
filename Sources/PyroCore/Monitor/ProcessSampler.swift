import Darwin
import Foundation

public struct ProcessUsage: Identifiable, Hashable, Sendable {
    public var pid: Int32
    public var name: String
    public var path: String
    /// 1.0 is one full core, as in Activity Monitor.
    public var cpu: Double
    public var memory: Int64
    public var ownedByUser: Bool
    public var id: Int32 { pid }

    /// The outermost app this process lives in, so helpers count towards their app.
    public var appPath: String? {
        guard let r = path.range(of: ".app/") else { return nil }
        return String(path[..<r.lowerBound]) + ".app"
    }
}

public struct AppUsage: Identifiable, Hashable, Sendable {
    public var path: String
    public var name: String
    public var cpu: Double
    public var memory: Int64
    public var processes: Int
    public var id: String { path }
}

public final class ProcessSampler {
    private var last: [Int32: (start: UInt64, time: UInt64)] = [:]
    private var lastDate: UInt64 = 0

    public init() {}

    /// The user's processes are measured exactly. Ones owned by the system are not readable directly,
    /// so their figures come from `ps`. The first sample reports no CPU for the user's processes.
    public func sample() -> [ProcessUsage] {
        let now = mach_absolute_time()
        let elapsed = Double(now - lastDate)
        var next: [Int32: (start: UInt64, time: UInt64)] = [:]
        var out: [ProcessUsage] = [], covered = Set<Int32>()

        var pids = [Int32](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 64)
        let n = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<Int32>.size))
        for pid in pids.prefix(Int(max(0, n))) where pid > 0 {
            var usage = rusage_info_v4()
            let ok = withUnsafeMutablePointer(to: &usage) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
            }
            guard ok == 0 else { continue }
            covered.insert(pid)
            // Both the clock and these times are in the same mach units, so the ratio needs no conversion.
            let time = usage.ri_user_time + usage.ri_system_time
            next[pid] = (usage.ri_proc_start_abstime, time)
            var cpu = 0.0
            if let l = last[pid], l.start == usage.ri_proc_start_abstime, time >= l.time, lastDate > 0, elapsed > 0 { cpu = Double(time - l.time) / elapsed }
            let path = Self.path(pid)
            out.append(ProcessUsage(pid: pid, name: (path as NSString).lastPathComponent, path: path, cpu: cpu, memory: Int64(usage.ri_phys_footprint), ownedByUser: true))
        }
        last = next; lastDate = now
        if let ps = Shell.run("/bin/ps", ["-Aceo", "pid=,pcpu=,rss=,comm="], timeout: 5) {
            out += Self.parse(ps.text).filter { !covered.contains($0.pid) }
        }
        return out
    }

    static func parse(_ text: String) -> [ProcessUsage] {
        text.split(separator: "\n").compactMap { line in
            let p = line.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
            guard p.count == 4, let pid = Int32(p[0]), let cpu = Double(p[1].replacingOccurrences(of: ",", with: ".")), let rss = Int64(p[2]) else { return nil }
            return ProcessUsage(pid: pid, name: p[3].trimmingCharacters(in: .whitespaces), path: "", cpu: cpu / 100, memory: rss * 1024, ownedByUser: false)
        }
    }

    private static func path(_ pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 4096)
        if proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 { return String(cString: buffer) }
        proc_name(pid, &buffer, UInt32(buffer.count))
        return String(cString: buffer)
    }

    /// Adds helpers to the app they belong to.
    public static func apps(_ processes: [ProcessUsage]) -> [AppUsage] {
        var table: [String: AppUsage] = [:]
        for p in processes {
            guard let path = p.appPath else { continue }
            var a = table[path] ?? AppUsage(path: path, name: ((path as NSString).lastPathComponent as NSString).deletingPathExtension, cpu: 0, memory: 0, processes: 0)
            a.cpu += p.cpu; a.memory += p.memory; a.processes += 1
            table[path] = a
        }
        return Array(table.values)
    }
}
