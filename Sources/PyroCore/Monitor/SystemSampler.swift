import Darwin
import Foundation
import IOKit
import IOKit.ps

public struct CPUUsage: Equatable, Sendable {
    public var user = 0.0, system = 0.0
    public var total: Double { user + system }
    public init(user: Double = 0, system: Double = 0) { self.user = user; self.system = system }
}

public struct MemoryUsage: Equatable, Sendable {
    public enum Pressure: Int, Sendable { case normal = 1, warning = 2, critical = 4 }
    public var total: Int64 = 0, app: Int64 = 0, wired: Int64 = 0, compressed: Int64 = 0, cached: Int64 = 0, swap: Int64 = 0
    public var pressure: Pressure = .normal
    /// The same sum Activity Monitor calls Memory Used. Cached files are left out because macOS gives them up on demand.
    public var used: Int64 { app + wired + compressed }
    public var fraction: Double { total > 0 ? Double(used) / Double(total) : 0 }
}

public struct NetworkRate: Equatable, Sendable {
    /// Bytes per second.
    public var received = 0.0, sent = 0.0
    public init(received: Double = 0, sent: Double = 0) { self.received = received; self.sent = sent }
}

public struct BatteryInfo: Equatable, Sendable {
    public var percent: Int
    public var charging: Bool
    public var pluggedIn: Bool
    /// Minutes until empty, or until full while charging. Nil while macOS is still working it out.
    public var minutesLeft: Int?
    public var cycles: Int?
    /// Current full charge compared with when the battery was new.
    public var health: Double?
    public var celsius: Double?
}

public struct SystemSample: Sendable {
    public var date: Date
    public var cpu: CPUUsage
    public var memory: MemoryUsage
    public var network: NetworkRate
}

/// Reads live figures from the kernel. Rates need two readings, so the first sample reports zero for them.
public final class SystemSampler {
    private struct Ticks { var user: UInt32, system: UInt32, idle: UInt32, nice: UInt32 }
    private var lastTicks: Ticks?
    private var lastNetwork: (date: Date, received: UInt64, sent: UInt64)?

    public init() {}

    public func sample(at now: Date = Date()) -> SystemSample {
        SystemSample(date: now, cpu: cpu(), memory: Self.memory(), network: network(now))
    }

    private func cpu() -> CPUUsage {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / MemoryLayout<integer_t>.stride)
        let ok = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count) }
        }
        guard ok == KERN_SUCCESS else { return CPUUsage() }
        let t = Ticks(user: info.cpu_ticks.0, system: info.cpu_ticks.1, idle: info.cpu_ticks.2, nice: info.cpu_ticks.3)
        defer { lastTicks = t }
        guard let l = lastTicks else { return CPUUsage() }
        // The counters are 32-bit and wrap around, which wrapping subtraction handles.
        return Self.usage(user: t.user &- l.user, system: t.system &- l.system, idle: t.idle &- l.idle, nice: t.nice &- l.nice)
    }

    static func usage(user: UInt32, system: UInt32, idle: UInt32, nice: UInt32) -> CPUUsage {
        let all = Double(user) + Double(system) + Double(idle) + Double(nice)
        guard all > 0 else { return CPUUsage() }
        return CPUUsage(user: (Double(user) + Double(nice)) / all, system: Double(system) / all)
    }

    public static func memory() -> MemoryUsage {
        var m = MemoryUsage()
        m.total = Int64(ProcessInfo.processInfo.physicalMemory)
        var vm = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let ok = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count) }
        }
        if ok == KERN_SUCCESS {
            let page = Int64(getpagesize())
            m.app = max(0, Int64(vm.internal_page_count) - Int64(vm.purgeable_count)) * page
            m.wired = Int64(vm.wire_count) * page
            m.compressed = Int64(vm.compressor_page_count) * page
            m.cached = (Int64(vm.external_page_count) + Int64(vm.purgeable_count)) * page
        }
        var swap = xsw_usage(), size = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swap, &size, nil, 0) == 0 { m.swap = Int64(swap.xsu_used) }
        var level: Int32 = 1; size = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 { m.pressure = .init(rawValue: Int(level)) ?? .normal }
        return m
    }

    private func network(_ now: Date) -> NetworkRate {
        guard let (received, sent) = Self.networkTotals() else { return NetworkRate() }
        defer { lastNetwork = (now, received, sent) }
        guard let l = lastNetwork else { return NetworkRate() }
        return Self.rate(seconds: now.timeIntervalSince(l.date), received: (l.received, received), sent: (l.sent, sent))
    }

    static func rate(seconds: TimeInterval, received: (UInt64, UInt64), sent: (UInt64, UInt64)) -> NetworkRate {
        // Totals drop when an adapter disappears; that is not negative traffic.
        guard seconds > 0.05 else { return NetworkRate() }
        func per(_ v: (UInt64, UInt64)) -> Double { v.1 >= v.0 ? Double(v.1 - v.0) / seconds : 0 }
        return NetworkRate(received: per(received), sent: per(sent))
    }

    /// Bytes through real adapters since startup. VPN tunnels are skipped, since their traffic also passes through an adapter.
    static func networkTotals() -> (UInt64, UInt64)? {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var length = 0
        guard sysctl(&mib, 6, nil, &length, nil, 0) == 0, length > 0 else { return nil }
        length += 4096
        var buffer = [UInt8](repeating: 0, count: length)
        guard sysctl(&mib, 6, &buffer, &length, nil, 0) == 0 else { return nil }
        var received: UInt64 = 0, sent: UInt64 = 0
        buffer.withUnsafeBytes { raw in
            var at = 0
            while at + MemoryLayout<if_msghdr>.size <= length {
                let header = raw.loadUnaligned(fromByteOffset: at, as: if_msghdr.self)
                guard header.ifm_msglen > 0 else { break }
                if Int32(header.ifm_type) == RTM_IFINFO2, at + MemoryLayout<if_msghdr2>.size <= length {
                    let m = raw.loadUnaligned(fromByteOffset: at, as: if_msghdr2.self)
                    var name = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
                    if if_indextoname(UInt32(m.ifm_index), &name) != nil {
                        let n = String(cString: name)
                        if n.hasPrefix("en") || n.hasPrefix("pdp_ip") { received += m.ifm_data.ifi_ibytes; sent += m.ifm_data.ifi_obytes }
                    }
                }
                at += Int(header.ifm_msglen)
            }
        }
        return (received, sent)
    }

    /// Nil on a Mac without a battery.
    public static func battery() -> BatteryInfo? {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = d[kIOPSCurrentCapacityKey] as? Int, let maximum = d[kIOPSMaxCapacityKey] as? Int, maximum > 0 else { continue }
            let charging = d[kIOPSIsChargingKey] as? Bool ?? false
            let plugged = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            let minutes = d[charging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int ?? -1
            var b = BatteryInfo(percent: current * 100 / maximum, charging: charging, pluggedIn: plugged, minutesLeft: minutes > 0 ? minutes : nil)
            let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
            if service != 0 {
                func number(_ key: String) -> Int? { IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Int }
                b.cycles = number("CycleCount")
                if let design = number("DesignCapacity"), design > 0, let full = number("AppleRawMaxCapacity") ?? number("NominalChargeCapacity") { b.health = min(1, Double(full) / Double(design)) }
                if let t = number("Temperature") { b.celsius = Double(t) / 100 }
                IOObjectRelease(service)
            }
            return b
        }
        return nil
    }

    public static var uptime: TimeInterval {
        var boot = timeval(), size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0 else { return ProcessInfo.processInfo.systemUptime }
        return Date().timeIntervalSince1970 - TimeInterval(boot.tv_sec)
    }
}
