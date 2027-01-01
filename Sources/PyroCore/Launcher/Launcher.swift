import Foundation

/// A website, app or folder the user can open by name or keyword.
public struct LauncherItem: Codable, Identifiable, Hashable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable { case search, website, app, folder }
    public var id: UUID
    public var title: String
    /// Typed first in the command bar, such as "gs" for Google Scholar.
    public var keyword: String
    public var kind: Kind
    /// A web address (with `{query}` for searches) or a file path.
    public var target: String

    public init(id: UUID = UUID(), title: String, keyword: String = "", kind: Kind, target: String) {
        self.id = id; self.title = title; self.keyword = keyword; self.kind = kind; self.target = target
    }

    /// The address to open, or nil if it is not a usable web address.
    public func url(query: String = "") -> URL? {
        switch kind {
        case .app, .folder:
            return target.isEmpty ? nil : URL(fileURLWithPath: (target as NSString).expandingTildeInPath)
        case .search, .website:
            // Everything that could change the meaning of an address must be escaped inside a query.
            var allowed = CharacterSet.alphanumerics
            allowed.insert(charactersIn: "-._~")
            let escaped = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
            var text = target.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "{query}", with: escaped)
            if !text.contains("://") { text = "https://" + text }
            guard let url = URL(string: text), let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme), url.host?.isEmpty == false else { return nil }
            return url
        }
    }

    public var problem: String? {
        if title.trimmingCharacters(in: .whitespaces).isEmpty { return "Give it a name." }
        if keyword.contains(" ") { return "Keywords cannot contain spaces." }
        if kind == .search, !target.contains("{query}") { return "Put {query} where the search words should go." }
        if url(query: "test") == nil { return kind == .app || kind == .folder ? "Choose what to open." : "Enter a web address." }
        return nil
    }

    public static let defaults: [LauncherItem] = [
        .init(title: "Google Scholar", keyword: "gs", kind: .search, target: "https://scholar.google.com/scholar?q={query}"),
        .init(title: "PubMed", keyword: "pm", kind: .search, target: "https://pubmed.ncbi.nlm.nih.gov/?term={query}"),
        .init(title: "arXiv", keyword: "ax", kind: .search, target: "https://arxiv.org/search/?query={query}&searchtype=all"),
        .init(title: "Semantic Scholar", keyword: "ss", kind: .search, target: "https://www.semanticscholar.org/search?q={query}"),
        .init(title: "Google", keyword: "g", kind: .search, target: "https://www.google.com/search?q={query}"),
        .init(title: "DuckDuckGo", keyword: "d", kind: .search, target: "https://duckduckgo.com/?q={query}"),
        .init(title: "Wikipedia", keyword: "w", kind: .search, target: "https://en.wikipedia.org/w/index.php?search={query}"),
        .init(title: "GitHub", keyword: "gh", kind: .search, target: "https://github.com/search?q={query}"),
        .init(title: "YouTube", keyword: "yt", kind: .search, target: "https://www.youtube.com/results?search_query={query}"),
    ]
}

public enum Matcher {
    /// How well `query` fits `text`; nil means not at all. Letters must appear in order.
    /// Whole words, word starts and runs score higher.
    public static func score(_ query: String, _ text: String) -> Int? {
        let q = Array(fold(query)), t = Array(fold(text))
        guard !q.isEmpty else { return 0 }
        guard q.count <= t.count else { return nil }
        let joined = String(t), wanted = String(q)
        if joined == wanted { return 1000 }
        if joined.hasPrefix(wanted) { return 800 - t.count }
        if joined.contains(" " + wanted) { return 650 - t.count }
        if joined.contains(wanted) { return 500 - t.count }
        var i = 0, points = 0, previous = -2
        for (j, c) in t.enumerated() where i < q.count && c == q[i] {
            points += j == previous + 1 ? 12 : 2
            if j == 0 || t[j - 1] == " " { points += 15 }
            previous = j; i += 1
        }
        return i == q.count ? points : nil
    }

    private static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).trimmingCharacters(in: .whitespaces)
    }

    /// Splits "gs deep learning" into the item whose keyword is "gs" and the words after it.
    public static func keyword(_ input: String, in items: [LauncherItem]) -> (LauncherItem, String)? {
        let parts = input.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        guard let first = parts.first, let item = items.first(where: { !$0.keyword.isEmpty && $0.keyword.caseInsensitiveCompare(String(first)) == .orderedSame }) else { return nil }
        return (item, parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : "")
    }
}

/// Plain arithmetic for the command bar: + - * / ^ %, brackets and decimals.
public enum Calculator {
    public static func evaluate(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: "×", with: "*").replacingOccurrences(of: "÷", with: "/").replacingOccurrences(of: ",", with: "").filter { !$0.isWhitespace }
        guard cleaned.count < 200, cleaned.contains(where: \.isNumber), cleaned.dropFirst().contains(where: { "+-*/^%".contains($0) }) else { return nil }
        var p = Parser(Array(cleaned))
        guard let v = p.sum(), p.at == p.c.count, v.isFinite else { return nil }
        return v
    }

    private struct Parser {
        let c: [Character]; var at = 0, depth = 0
        init(_ c: [Character]) { self.c = c }
        mutating func take(_ options: String) -> Character? {
            guard at < c.count, options.contains(c[at]) else { return nil }
            at += 1; return c[at - 1]
        }
        mutating func sum() -> Double? {
            guard var v = product() else { return nil }
            while let op = take("+-") { guard let r = product() else { return nil }; v = op == "+" ? v + r : v - r }
            return v
        }
        mutating func product() -> Double? {
            guard var v = signed() else { return nil }
            while let op = take("*/") { guard let r = signed() else { return nil }; v = op == "*" ? v * r : v / r }
            return v
        }
        // -2^2 is -4, as in ordinary notation.
        mutating func signed() -> Double? {
            if take("-") != nil { return signed().map { -$0 } }
            if take("+") != nil { return signed() }
            return power()
        }
        mutating func power() -> Double? {
            guard let base = atom() else { return nil }
            if take("^") != nil { guard let e = signed() else { return nil }; return pow(base, e) }
            return base
        }
        mutating func atom() -> Double? {
            var v: Double
            if take("(") != nil {
                depth += 1; guard depth < 40, let inner = sum(), take(")") != nil else { return nil }
                depth -= 1; v = inner
            } else {
                let from = at
                while at < c.count, c[at].isASCII, c[at].isNumber || c[at] == "." { at += 1 }
                guard at > from, let n = Double(String(c[from..<at])) else { return nil }
                v = n
            }
            while take("%") != nil { v /= 100 }
            return v
        }
    }
}
