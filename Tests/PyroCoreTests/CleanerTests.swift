import Foundation
import Testing
@testable import PyroCore

/// A pretend home folder. Nothing in these tests goes near the real one.
final class Sandbox {
    let root: URL
    var home: String { root.appendingPathComponent("home").path }
    var temp: String { root.appendingPathComponent("tmp").path }
    var bin: URL { root.appendingPathComponent("bin") }

    init() {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent("pyro-test-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        root = URL(fileURLWithPath: SafetyPolicy.real(base.path)!)
        for d in ["home", "tmp", "bin"] { try! FileManager.default.createDirectory(at: root.appendingPathComponent(d), withIntermediateDirectories: true) }
    }
    deinit { try? FileManager.default.removeItem(at: root) }

    @discardableResult
    func file(_ path: String, _ text: String = "hello", daysOld: Double = 0) -> String {
        let full = path.hasPrefix("/") ? path : home + "/" + path
        try! FileManager.default.createDirectory(atPath: (full as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try! Data(text.utf8).write(to: URL(fileURLWithPath: full))
        try! FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-daysOld * 86400)], ofItemAtPath: full)
        return full
    }

    func link(_ path: String, to target: String) -> String {
        let full = home + "/" + path
        try! FileManager.default.createSymbolicLink(atPath: full, withDestinationPath: target)
        return full
    }

    func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) }
    var policy: SafetyPolicy { SafetyPolicy(home: home) }

    var remover: Remover {
        let bin = self.bin
        return Remover(policy: policy) { url in
            let to = bin.appendingPathComponent(url.lastPathComponent)
            try FileManager.default.moveItem(at: url, to: to)
            return to
        }
    }
}

@Suite struct SafetyPolicyTests {
    @Test(arguments: ["/System/Library/CoreServices", "/Library/Preferences", "/usr/bin/env", "/bin/ls", "/Applications", "/Users", "/"])
    func systemPathsAreRefused(path: String) {
        #expect(throws: SafetyError.self) { try SafetyPolicy().checkUserChoice(path) }
    }

    @Test func personalFoldersAreRefusedButTheirFilesAreNot() throws {
        let s = Sandbox()
        let doc = s.file("Documents/report.pdf")
        s.file("Library/Caches/app/x"); s.file("Library/Keychains/login.db"); s.file(".ssh/id")
        for p in ["Documents", "Library", "Library/Caches", "Library/Keychains", "Library/Keychains/login.db", ".ssh/id"] {
            #expect(throws: SafetyError.protected) { try s.policy.checkUserChoice(s.home + "/" + p) }
        }
        #expect(throws: SafetyError.self) { try s.policy.checkUserChoice(s.home) }
        try s.policy.checkUserChoice(doc)
    }

    @Test func junkMustStayInsideItsFolder() throws {
        let s = Sandbox()
        let cache = s.file("Library/Caches/app/x")
        let doc = s.file("Documents/report.pdf")
        let root = s.home + "/Library/Caches"
        try s.policy.check(cache, inside: root)
        #expect(throws: SafetyError.outsideAllowedFolder) { try s.policy.check(doc, inside: root) }
        #expect(throws: SafetyError.outsideAllowedFolder) { try s.policy.check(root, inside: root) }
        #expect(throws: SafetyError.outsideAllowedFolder) { try s.policy.check(root + "/app/../../../Documents/report.pdf", inside: root) }
    }

    @Test func aFolderSwappedForALinkIsCaught() throws {
        let s = Sandbox()
        s.file("Documents/report.pdf")
        s.file("Library/Caches/keep")
        _ = s.link("Library/Caches/app", to: s.home + "/Documents")
        #expect(throws: SafetyError.outsideAllowedFolder) {
            try s.policy.check(s.home + "/Library/Caches/app/report.pdf", inside: s.home + "/Library/Caches")
        }
    }

    @Test func similarNamesAreNotInside() {
        #expect(!SafetyPolicy.isInside("/a/CachesOther/x", "/a/Caches"))
        #expect(!SafetyPolicy.isInside("/a/Caches", "/a/Caches"))
        #expect(SafetyPolicy.isInside("/a/caches/x", "/a/Caches"))
    }
}

@Suite struct JunkScannerTests {
    private func scan(_ s: Sandbox, running: Set<String> = []) -> JunkReport {
        JunkScanner(catalog: JunkCatalog(home: s.home, temporary: s.temp), running: running).scan()!
    }

    @Test func sortsThingsIntoTheRightCategory() {
        let s = Sandbox()
        s.file("Library/Caches/com.example.app/blob")
        s.file("Library/Caches/com.apple.bird/blob")
        s.file("Library/Caches/Google/Chrome/Default/Cache/f")
        s.file("Library/Caches/Homebrew/pkg")
        s.file("Downloads/old.dmg", daysOld: 60); s.file("Downloads/new.dmg"); s.file("Downloads/old.pdf", daysOld: 60)
        s.file("Library/Logs/old.log", daysOld: 20); s.file("Library/Logs/new.log")
        s.file(s.temp + "/stale/file", daysOld: 20); s.file(s.temp + "/fresh/file")
        let r = scan(s)
        func names(_ k: JunkKind) -> [String] { r.items(k).map { ($0.path as NSString).lastPathComponent } }
        #expect(names(.appCaches) == ["com.example.app"])
        #expect(names(.browserCaches) == ["Default"])
        #expect(names(.developer) == ["pkg"])
        #expect(names(.installers) == ["old.dmg"])
        #expect(names(.logs) == ["old.log"])
        #expect(names(.temporary) == ["stale"])
    }

    @Test func aFolderWithOneRecentFileIsNotOld() {
        let s = Sandbox()
        s.file(s.temp + "/mixed/a", daysOld: 30); s.file(s.temp + "/mixed/deep/b")
        #expect(scan(s).items(.temporary).isEmpty)
    }

    @Test func marksCachesOfOpenApps() {
        let s = Sandbox()
        s.file("Library/Caches/com.example.app/blob"); s.file("Library/Caches/com.other/blob")
        let r = scan(s, running: ["com.example.app"])
        #expect(r.items.filter(\.inUse).map(\.name) == ["com.example.app"])
    }

    @Test func linksAreIgnoredAndNotFollowed() {
        let s = Sandbox()
        s.file("Documents/big", String(repeating: "x", count: 100_000))
        s.file("Library/Caches/real/f")
        _ = s.link("Library/Caches/alias", to: s.home + "/Documents")
        #expect(scan(s).items(.appCaches).map(\.name) == ["real"])
    }

    @Test func cancellingReturnsNothing() async {
        let s = Sandbox()
        s.file("Library/Caches/a/f")
        let catalog = JunkCatalog(home: s.home, temporary: s.temp)
        let task = Task.detached { () -> Bool in
            while !Task.isCancelled { await Task.yield() }
            return JunkScanner(catalog: catalog).scan() == nil
        }
        task.cancel()
        #expect(await task.value)
    }
}

@Suite struct RemoverTests {
    @Test func movesThenRestores() throws {
        let s = Sandbox()
        let path = s.file("Library/Caches/app/blob")
        let out = s.remover.moveToTrash([.init(path: path, bytes: 5, scope: .junk(root: s.home + "/Library/Caches"))])
        #expect(out.removed.count == 1 && out.bytes == 5)
        #expect(!s.exists(path))
        try Restorer.restore(out.removed[0])
        #expect(s.exists(path))
        #expect(throws: RestoreError.notInTrash) { try Restorer.restore(out.removed[0]) }
    }

    @Test func restoreNeverOverwrites() throws {
        let s = Sandbox()
        let path = s.file("Documents/a.txt", "first")
        let out = s.remover.moveToTrash([.init(path: path, bytes: 5, scope: .chosen)])
        s.file("Documents/a.txt", "second")
        #expect(throws: RestoreError.occupied) { try Restorer.restore(out.removed[0]) }
        #expect(try String(contentsOfFile: path, encoding: .utf8) == "second")
    }

    @Test func oneRefusalDoesNotStopTheRest() {
        let s = Sandbox()
        let good = s.file("Library/Caches/app/blob")
        let bad = s.file("Documents/keep.txt")
        let root = s.home + "/Library/Caches"
        let out = s.remover.moveToTrash([.init(path: bad, bytes: 1, scope: .junk(root: root)), .init(path: good, bytes: 1, scope: .junk(root: root))])
        #expect(out.failed.map(\.path) == [bad])
        #expect(out.removed.map(\.original) == [good])
        #expect(s.exists(bad))
    }

    @Test func permanentDeletionWorksOnlyInsideTheTrash() {
        let s = Sandbox()
        let binned = s.file(".Trash/old.txt"), doc = s.file("Documents/keep.txt"), cache = s.file("Library/Caches/a/b")
        let out = s.remover.emptyFromTrash([binned, doc, cache].map { .init(path: $0, bytes: 1, scope: .chosen) })
        #expect(out.removed.map(\.original) == [binned])
        #expect(!s.exists(binned) && s.exists(doc) && s.exists(cache))
    }

    @Test func emptyingALinkInTheTrashLeavesItsTarget() {
        let s = Sandbox()
        let doc = s.file("Documents/keep.txt"); s.file(".Trash/x")
        let link = s.link(".Trash/folder", to: s.home + "/Documents")
        _ = s.remover.emptyFromTrash([.init(path: link, bytes: 0, scope: .chosen)])
        #expect(s.exists(doc) && !s.exists(link))
    }
}
