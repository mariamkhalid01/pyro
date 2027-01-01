import Foundation

public enum RoutineStep: Codable, Hashable, Sendable {
    case open(path: String)
    case website(String)
    case focus(minutes: Int, label: String)
    /// One of Pyro's quick actions, by its identifier.
    case action(String)
    case keepAwake(minutes: Int)
    case wait(seconds: Int)
    case notify(String)
    /// A shortcut from Apple's Shortcuts app, by name.
    case shortcut(String)
    case clean([JunkKind])

    public var removesFiles: Bool { if case .clean = self { return true }; return false }

    /// What a routine may clean without someone watching: only things that are rebuilt by themselves.
    public static let cleanable: [JunkKind] = JunkKind.allCases.filter(\.selectedByDefault)

    public var problem: String? {
        switch self {
        case .open(let p): return p.isEmpty ? "Choose an app, file or folder to open." : nil
        case .website(let a): return LauncherItem(title: "x", kind: .website, target: a).url() == nil ? "Enter a web address." : nil
        case .shortcut(let n): return n.trimmingCharacters(in: .whitespaces).isEmpty ? "Choose a shortcut." : nil
        case .notify(let t): return t.trimmingCharacters(in: .whitespaces).isEmpty ? "Write the reminder." : nil
        case .clean(let k): return k.isEmpty ? "Choose what to clean." : nil
        default: return nil
        }
    }
}

public enum RoutineTrigger: Codable, Hashable, Sendable {
    case manual
    /// Weekdays are numbered as in `Calendar`: 1 is Sunday.
    case schedule(hour: Int, minute: Int, weekdays: Set<Int>)
    case focusStarted
    case focusFinished
    case pyroOpened
}

public struct Routine: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var enabled: Bool
    public var trigger: RoutineTrigger
    public var steps: [RoutineStep]
    public var lastRun: Date?

    public init(id: UUID = UUID(), name: String, enabled: Bool = true, trigger: RoutineTrigger = .manual, steps: [RoutineStep] = [], lastRun: Date? = nil) {
        self.id = id; self.name = name; self.enabled = enabled; self.trigger = trigger; self.steps = steps; self.lastRun = lastRun
    }

    public var removesFiles: Bool { steps.contains(where: \.removesFiles) }

    public var problem: String? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return "Give the routine a name." }
        if steps.isEmpty { return "Add at least one step." }
        if case .schedule(_, _, let days) = trigger, days.isEmpty { return "Choose at least one day." }
        // A focus step would set off the same routine again, for ever.
        if trigger == .focusStarted, steps.contains(where: { if case .focus = $0 { return true }; return $0 == .action("focus.start") }) {
            return "A routine that runs when focus starts cannot start focus itself."
        }
        return steps.lazy.compactMap(\.problem).first
    }

    /// The first scheduled time strictly after `date`. Nil when off or not on a schedule.
    public func nextRun(after date: Date, calendar: Calendar = .current) -> Date? {
        guard enabled, case .schedule(let hour, let minute, let days) = trigger else { return nil }
        return days.compactMap {
            calendar.nextDate(after: date, matching: DateComponents(hour: hour, minute: minute, second: 0, weekday: $0), matchingPolicy: .nextTime)
        }.min()
    }

    /// True if a scheduled time passed since `last` and was no more than `grace` ago.
    /// The grace period lets a routine still run if the Mac was briefly asleep, without running hours late.
    public func isDue(since last: Date, now: Date, grace: TimeInterval = 1800, calendar: Calendar = .current) -> Bool {
        guard let next = nextRun(after: max(last, now.addingTimeInterval(-grace)), calendar: calendar) else { return false }
        return next <= now
    }

    public static let templates: [(String, String, Routine)] = [
        ("Research workspace", "Opens your sources and starts a long focus session.",
         Routine(name: "Research workspace", steps: [.website("https://scholar.google.com"), .website("https://pubmed.ncbi.nlm.nih.gov"), .open(path: "/System/Applications/Notes.app"), .focus(minutes: 50, label: "Research")])),
        ("Deep work", "Keeps the Mac awake for a 90 minute session.",
         Routine(name: "Deep work", steps: [.keepAwake(minutes: 90), .focus(minutes: 90, label: "Deep work")])),
        ("Morning start", "Opens Mail and Calendar on weekday mornings.",
         Routine(name: "Morning start", trigger: .schedule(hour: 9, minute: 0, weekdays: [2, 3, 4, 5, 6]), steps: [.open(path: "/System/Applications/Calendar.app"), .open(path: "/System/Applications/Mail.app")])),
        ("Weekly tidy", "Moves old logs and temporary files to the Trash every Friday.",
         Routine(name: "Weekly tidy", trigger: .schedule(hour: 17, minute: 0, weekdays: [6]), steps: [.clean([.logs, .temporary])])),
        ("Stretch after focus", "A nudge to move when a session ends.",
         Routine(name: "Stretch after focus", trigger: .focusFinished, steps: [.notify("Stand up, stretch and look at something far away.")])),
    ]
}
