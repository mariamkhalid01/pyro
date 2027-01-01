import Foundation
import Testing
@testable import PyroCore

@Suite struct LauncherTests {
    @Test func queriesCannotChangeTheAddress() {
        let i = LauncherItem(title: "S", kind: .search, target: "https://x.org/?q={query}&k=1")
        #expect(i.url(query: "a&b=c #d/é")?.absoluteString == "https://x.org/?q=a%26b%3Dc%20%23d%2F%C3%A9&k=1")
    }

    @Test func onlyWebAddressesAreAccepted() {
        func web(_ t: String) -> URL? { LauncherItem(title: "x", kind: .website, target: t).url() }
        #expect(web("example.com")?.absoluteString == "https://example.com")
        #expect(web("javascript:alert(1)")?.scheme != "javascript")
        #expect(web("file:///etc/passwd") == nil)
        #expect(web("ftp://example.com") == nil)
        #expect(web("") == nil)
    }

    @Test func defaultsAreValidWithUniqueKeywords() {
        #expect(LauncherItem.defaults.allSatisfy { $0.problem == nil })
        #expect(Set(LauncherItem.defaults.map(\.keyword)).count == LauncherItem.defaults.count)
    }

    @Test func keywordNeedsToBeAWholeWord() {
        let r = Matcher.keyword("GS  deep learning ", in: LauncherItem.defaults)
        #expect(r?.0.title == "Google Scholar" && r?.1 == "deep learning")
        #expect(Matcher.keyword("gsx deep", in: LauncherItem.defaults) == nil)
    }

    @Test func betterMatchesScoreHigher() {
        let s = { Matcher.score("cl", $0) }
        #expect(s("Clean keyboard")! > s("Open clipboard")!)
        #expect(s("Open clipboard")! > s("Cool")!)
        #expect(Matcher.score("xyz", "Clean") == nil)
        #expect(Matcher.score("cafe", "Café") == 1000)
    }

    @Test(arguments: [("2+3*4", 14.0), ("(2+3)*4", 20), ("-2^2", -4), ("2^3^2", 512), ("15% * 200", 30), ("1,000/4", 250), ("7 × 6", 42)])
    func calculates(text: String, answer: Double) { #expect(Calculator.evaluate(text) == answer) }

    @Test(arguments: ["", "hello", "42", "2+", "(1+2", "1/0", "2 ** 3", "1.2.3+1"])
    func refusesNonsense(text: String) { #expect(Calculator.evaluate(text) == nil) }
}

@Suite struct ClipboardTests {
    private let t = Date(timeIntervalSince1970: 0)

    @Test func repeatsMoveToTheTopAndPinsSurviveTheLimit() {
        var h = ClipboardHistory(limit: 2)
        h.add("keep", source: nil, at: t); h.togglePin(h.entries[0].id)
        for s in ["a", "b", "c", "b"] { h.add(s, source: nil, at: t) }
        #expect(h.entries.map(\.text) == ["b", "c", "keep"])
        #expect(h.search("").map(\.text) == ["keep", "b", "c"])
        h.clearUnpinned()
        #expect(h.entries.map(\.text) == ["keep"])
    }

    @Test func blankHugeAndPrivateCopiesAreLeftOut() {
        var h = ClipboardHistory()
        let blank = h.add(" \n", source: nil, at: t), huge = h.add(String(repeating: "x", count: ClipboardHistory.longest + 1), source: nil, at: t)
        #expect(!blank && !huge)
        #expect(ClipboardHistory.isPrivate(types: ["public.utf8-plain-text", "org.nspasteboard.ConcealedType"]))
        #expect(!ClipboardHistory.isPrivate(types: ["public.utf8-plain-text"]))
    }

    @Test func holdingIsNotRestartedByRepeats() {
        var h = HoldDetector(seconds: 3)
        h.press(at: t); h.press(at: t + 2)
        #expect(!h.isHeld(at: t + 2.9) && h.isHeld(at: t + 3))
        h.release()
        #expect(h.progress(at: t + 10) == 0)
    }
}
