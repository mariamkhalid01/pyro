import CryptoKit
import Foundation

public enum TextTool: String, CaseIterable, Identifiable, Sendable {
    case formatJSON = "Format JSON", minifyJSON = "Shrink JSON"
    case encodeBase64 = "Encode Base64", decodeBase64 = "Decode Base64"
    case encodeURL = "Encode for a URL", decodeURL = "Decode a URL"
    case sha256 = "SHA-256", md5 = "MD5"
    case timestamp = "Unix time to date"
    case lower = "lowercase", upper = "UPPERCASE", title = "Title Case"
    case sortLines = "Sort lines", uniqueLines = "Remove repeated lines", joinLines = "Join lines"
    public var id: String { rawValue }

    public struct Problem: LocalizedError { public let errorDescription: String?; public init(_ s: String) { errorDescription = s } }

    public static let groups: [(String, [TextTool])] = [
        ("JSON", [.formatJSON, .minifyJSON]), ("Encoding", [.encodeBase64, .decodeBase64, .encodeURL, .decodeURL]),
        ("Hash", [.sha256, .md5]), ("Date", [.timestamp]), ("Text", [.lower, .upper, .title, .sortLines, .uniqueLines, .joinLines]),
    ]

    public func run(_ s: String, timeZone: TimeZone = .current) throws -> String {
        switch self {
        case .formatJSON, .minifyJSON: return try json(s)
        case .encodeBase64: return Data(s.utf8).base64EncodedString()
        case .decodeBase64:
            // Accepts the URL-safe alphabet and missing padding too.
            var b = s.filter { !$0.isWhitespace }.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
            while b.count % 4 != 0 { b += "=" }
            guard let d = Data(base64Encoded: b) else { throw Problem("This is not valid Base64.") }
            guard let t = String(data: d, encoding: .utf8) else { throw Problem("This decodes to \(d.count) bytes that are not text.") }
            return t
        case .encodeURL:
            var ok = CharacterSet.alphanumerics.intersection(CharacterSet(charactersIn: Unicode.Scalar(0)..<Unicode.Scalar(128))); ok.insert(charactersIn: "-._~")
            return s.addingPercentEncoding(withAllowedCharacters: ok) ?? s
        case .decodeURL:
            guard let t = s.removingPercentEncoding else { throw Problem("This has a broken % code in it.") }
            return t
        case .sha256: return SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
        case .md5: return Insecure.MD5.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
        case .timestamp:
            guard var n = Double(s.trimmingCharacters(in: .whitespacesAndNewlines)), n.isFinite, abs(n) < 1e15 else { throw Problem("Enter a number such as 1767225600.") }
            if abs(n) >= 1e11 { n /= 1000 }
            let f = ISO8601DateFormatter(); f.timeZone = timeZone
            return f.string(from: Date(timeIntervalSince1970: n))
        case .lower: return s.lowercased()
        case .upper: return s.uppercased()
        case .title: return s.capitalized
        case .sortLines: return s.components(separatedBy: "\n").sorted { $0.localizedStandardCompare($1) == .orderedAscending }.joined(separator: "\n")
        case .uniqueLines: var seen = Set<String>(); return s.components(separatedBy: "\n").filter { seen.insert($0).inserted }.joined(separator: "\n")
        case .joinLines: return s.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " ")
        }
    }

    private func json(_ s: String) throws -> String {
        // Checked by the system parser, but laid out by hand: re-encoding would reorder keys and change numbers.
        do { _ = try JSONSerialization.jsonObject(with: Data(s.utf8), options: .fragmentsAllowed) }
        catch {
            let why = (error as NSError).userInfo[NSDebugDescriptionErrorKey] as? String
            throw Problem("This is not valid JSON. \(why ?? "")")
        }
        var out = "", depth = 0, inString = false, escaped = false
        let pretty = self == .formatJSON
        let chars = Array(s.unicodeScalars)
        func newline() { if pretty { out += "\n" + String(repeating: "  ", count: depth) } }
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if inString {
                out.unicodeScalars.append(c)
                if escaped { escaped = false } else if c == "\\" { escaped = true } else if c == "\"" { inString = false }
            } else {
                switch c {
                case "\"": inString = true; out += "\""
                case "{", "[":
                    out.unicodeScalars.append(c)
                    var j = i + 1
                    while j < chars.count, chars[j].properties.isWhitespace { j += 1 }
                    if j < chars.count, chars[j] == (c == "{" ? "}" : "]") { out.unicodeScalars.append(chars[j]); i = j } else { depth += 1; newline() }
                case "}", "]": depth -= 1; newline(); out.unicodeScalars.append(c)
                case ",": out += ","; newline()
                case ":": out += pretty ? ": " : ":"
                default: if !c.properties.isWhitespace { out.unicodeScalars.append(c) }
                }
            }
            i += 1
        }
        return out
    }
}
