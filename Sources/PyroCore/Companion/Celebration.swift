import Foundation

/// A day worth fireworks. Birthdays are the only kind so far; another kind needs its own id, date and words.
public struct Celebration: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let message: String
    public init(id: String, title: String, message: String) { self.id = id; self.title = title; self.message = message }
}

/// A date that comes round every year, with no year attached because Pyro has no need to know it.
public struct YearlyDate: Codable, Equatable, Sendable {
    public var month: Int
    public var day: Int
    public init(month: Int, day: Int) {
        self.month = min(12, max(1, month))
        self.day = min(Self.days(in: self.month), max(1, day))
    }

    /// February has 29, so leap-day birthdays can be entered.
    public static func days(in month: Int) -> Int { [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][min(12, max(1, month)) - 1] }

    /// True on the day itself. In a year without 29 February, a leap-day birthday falls on the 28th.
    public func falls(on date: Date, in zone: TimeZone = .current) -> Bool {
        let c = Self.calendar(zone), now = c.dateComponents([.year, .month, .day], from: date)
        var day = day
        if month == 2, day == 29, c.range(of: .day, in: .month, for: date)?.count == 28 { day = 28 }
        return now.month == month && now.day == day
    }

    /// People may use another calendar on their Mac, but birthdays here are entered as ordinary months and days.
    static func calendar(_ zone: TimeZone) -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = zone; return c }
}

/// Everything about the birthday celebration that has to survive a restart.
public struct BirthdayPlan: Codable, Equatable, Sendable {
    public var date: YearlyDate?
    public var name = ""
    public var enabled = true
    /// Birthdays already celebrated, as "year-month-day". A set rather than "last year", so changing the
    /// clock or flying across time zones can neither repeat a celebration nor block the next one.
    public private(set) var celebrated: Set<String> = []
    public init() {}

    private func key(_ now: Date, _ zone: TimeZone) -> String? {
        date.map { "\(YearlyDate.calendar(zone).component(.year, from: now))-\($0.month)-\($0.day)" }
    }

    public func isDue(at now: Date, in zone: TimeZone = .current) -> Bool {
        guard enabled, let date, date.falls(on: now, in: zone), let key = key(now, zone) else { return false }
        return !celebrated.contains(key)
    }
    public mutating func markCelebrated(at now: Date, in zone: TimeZone = .current) { if let k = key(now, zone) { celebrated.insert(k) } }

    public var celebration: Celebration {
        let who = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return Celebration(id: "birthday", title: who.isEmpty ? "Happy birthday!" : "Happy birthday, \(who)!",
                           message: "Another lap of the sun, and you did it without wings. Today the fire is for you.")
    }
}
