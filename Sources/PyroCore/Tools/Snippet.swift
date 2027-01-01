import Foundation

public struct Snippet: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var text: String
    public init(id: UUID = UUID(), title: String = "", text: String = "") { self.id = id; self.title = title; self.text = text }

    /// Fills in {date}, {time} and {clipboard}. Each is replaced once, so copied text containing "{date}" stays as it is.
    public func filled(date: Date = Date(), clipboard: String = "", locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var day = Date.FormatStyle(date: .long, time: .omitted, locale: locale); day.timeZone = timeZone
        var time = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale); time.timeZone = timeZone
        let values = ["{date}": date.formatted(day), "{time}": date.formatted(time), "{clipboard}": clipboard]
        var out = "", rest = text[...]
        while let open = rest.firstIndex(of: "{") {
            out += rest[..<open]; rest = rest[open...]
            if let (key, value) = values.first(where: { rest.hasPrefix($0.key) }) { out += value; rest = rest.dropFirst(key.count) }
            else { out.append("{"); rest = rest.dropFirst() }
        }
        return out + rest
    }
}
