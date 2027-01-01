import CoreGraphics
import Foundation
import Testing
@testable import PyroCore

@Suite struct StorageScannerTests {
    private func big(_ n: Int) -> String { String(repeating: "x", count: n) }

    @Test func totalsMatchAPlainMeasure() {
        let s = Sandbox()
        s.file("A/one", big(200_000)); s.file("A/B/two", big(300_000)); s.file("C/three", big(50_000)); s.file("top", big(10))
        let r = StorageScanner.scan(s.home, smallest: 100_000)!
        #expect(r.root.bytes == FileWalker.measure(s.home).bytes)
        #expect(r.root.files == 4)
        #expect(r.root.children.map(\.name) == ["A"])
        #expect(r.root.children[0].children.map(\.name).sorted() == ["B", "one"])
        #expect(r.root.children.reduce(0) { $0 + $1.bytes } + r.root.smallBytes <= r.root.bytes)
    }

    @Test func removingCorrectsEveryTotalAbove() {
        let s = Sandbox()
        let two = s.file("A/B/two", big(300_000)); s.file("A/one", big(200_000))
        let r = StorageScanner.scan(s.home, smallest: 1000)!
        let before = r.root.bytes
        let gone = r.root.remove(two)
        #expect(gone >= 300_000)
        #expect(r.root.bytes == before - gone)
        #expect(r.root.files == 1)
    }

    @Test func treemapFillsTheSpaceInProportion() {
        let rect = CGRect(x: 0, y: 0, width: 300, height: 200)
        let tiles = Treemap.layout([60, 30, 10], in: rect)
        #expect(tiles.count == 3)
        #expect(abs(tiles[0].width * tiles[0].height - 36_000) < 1)
        #expect(abs(tiles.reduce(0) { $0 + $1.width * $1.height } - 60_000) < 1)
        #expect(tiles.allSatisfy { rect.insetBy(dx: -0.01, dy: -0.01).contains($0) })
        #expect(Treemap.layout([0, 0], in: rect) == [.zero, .zero])
    }
}

@Suite struct FileFinderTests {
    private func big(_ n: Int, _ c: Character = "x") -> String { String(repeating: c, count: n) }

    @Test func largeFilesSkipsLibraryAndPackages() {
        let s = Sandbox()
        s.file("Movies/a.mov", big(300_000)); s.file("Library/b.mov", big(300_000)); s.file("X.app/Contents/c", big(300_000)); s.file("small.txt")
        #expect(LargeFileFinder.find(in: s.home, minimum: 100_000)!.map(\.name) == ["a.mov"])
    }

    @Test func filterCombinesSizeTypeAndAge() {
        let now = Date()
        let old = FoundFile(path: "/a.mov", bytes: 500, modified: now - 400 * 86400), new = FoundFile(path: "/b.mov", bytes: 500, modified: now)
        var f = FileFilter(); f.minimumBytes = 100
        #expect(f.matches(old, now: now) && f.matches(new, now: now))
        f.untouchedDays = 365
        #expect(f.matches(old, now: now) && !f.matches(new, now: now))
        f.category = .audio
        #expect(!f.matches(old, now: now))
    }

    @Test func duplicatesNeedIdenticalContents() {
        let s = Sandbox()
        s.file("a.bin", big(200_000), daysOld: 5); s.file("sub/b.bin", big(200_000), daysOld: 1)
        // Same length and same beginning, but different at the very end.
        s.file("c.bin", big(199_999) + "y")
        try! FileManager.default.linkItem(atPath: s.home + "/a.bin", toPath: s.home + "/hardlink.bin")
        let g = DuplicateFinder.find(in: s.home, minimum: 1000)!
        #expect(g.count == 1)
        #expect(g[0].files.count == 2)
        #expect(g[0].recoverable == 200_000)
        #expect(!g[0].files.contains { $0.name == "c.bin" })
    }

    @Test func aChangedCopyIsNotRemoved() {
        let s = Sandbox()
        s.file("a.bin", big(5000)); let b = s.file("b.bin", big(5000)); let c = s.file("c.bin", big(5000))
        let g = DuplicateFinder.find(in: s.home, minimum: 1000)![0]
        s.file("b.bin", big(5000, "z"))
        #expect(DuplicateFinder.confirm(g, removing: [b, c]).map(\.path) == [c])
        // If every copy is marked, or the kept one changed, nothing may go.
        #expect(DuplicateFinder.confirm(g, removing: Set(g.files.map(\.path))).isEmpty)
        s.file("a.bin", "changed")
        #expect(DuplicateFinder.confirm(g, removing: [c]).isEmpty)
    }
}

@Suite struct AppInventoryTests {
    private func app(_ s: Sandbox, _ name: String, _ id: String) {
        s.file("Applications/\(name).app/Contents/Info.plist", "<plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>\(id)</string></dict></plist>")
    }

    @Test func findsOwnFilesAndLeavesNeighboursAlone() {
        let s = Sandbox()
        app(s, "Foo", "com.acme.foo"); app(s, "Foo Pro", "com.acme.foo.pro"); app(s, "Mail", "com.apple.mail")
        for f in ["Preferences/com.acme.foo.plist", "Preferences/com.acme.foo.pro.plist", "Preferences/com.acme.foobar.plist", "Caches/com.acme.foo.helper/x",
                  "Application Support/Foo/data", "Application Support/Foo Pro/data", "Group Containers/TEAM.com.acme.foo/x", "Containers/com.acme.foo/x"] { s.file("Library/" + f) }
        let inv = AppInventory(home: s.home, folders: [s.home + "/Applications"])
        let apps = inv.apps()
        #expect(apps.map(\.name) == ["Foo", "Foo Pro"])
        let found = inv.leftovers(of: apps[0], others: apps)
        func names(_ c: AppFile.Confidence) -> Set<String> { Set(found.filter { $0.confidence == c }.map { ($0.path as NSString).lastPathComponent }) }
        #expect(names(.certain) == ["com.acme.foo.plist", "com.acme.foo.helper", "com.acme.foo"])
        #expect(names(.possible) == ["Foo", "TEAM.com.acme.foo"])
    }

    @Test func aSecondCopyProtectsTheSharedFiles() {
        let s = Sandbox()
        app(s, "Foo", "com.acme.foo"); app(s, "Foo copy", "com.acme.foo"); s.file("Library/Preferences/com.acme.foo.plist")
        let inv = AppInventory(home: s.home, folders: [s.home + "/Applications"])
        let apps = inv.apps()
        #expect(inv.leftovers(of: apps[0], others: apps).isEmpty)
    }
}

@Suite struct StartupTests {
    @Test func readsDisabledListInBothFormats() {
        let text = "disabled services = {\n\t\"com.a\" => disabled\n\t\"com.b\" => enabled\n\t\"com.c\" => true\n}"
        #expect(StartupItems.parseDisabled(text) == ["com.a", "com.c"])
    }

    @Test func flagsItemsWhoseProgramIsGone() {
        let s = Sandbox()
        s.file("Library/LaunchAgents/x.plist", "<plist version=\"1.0\"><dict><key>Label</key><string>com.x</string><key>ProgramArguments</key><array><string>/nope/x</string></array><key>RunAtLoad</key><true/></dict></plist>")
        let item = StartupItems.list(home: s.home, disabled: ["com.x"]).first { $0.scope == .user }
        #expect(item?.broken == true && item?.enabled == false && item?.runsAtLogin == true)
    }

    @Test func shellReturnsOutputAndStatus() {
        #expect(Shell.run("/bin/echo", ["hi; whoami"])?.text == "hi; whoami\n")
        #expect(Shell.run("/usr/bin/false", [])?.status != 0)
        #expect(Shell.run("/no/such/tool", []) == nil)
    }
}
