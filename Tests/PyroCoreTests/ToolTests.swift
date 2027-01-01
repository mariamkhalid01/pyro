import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import PyroCore

@Suite struct ToolTests {
    @Test func windowsTileWithoutGaps() {
        let s = CGRect(x: 100, y: 25, width: 1511, height: 957), w = CGRect(x: 0, y: 0, width: 400, height: 300)
        #expect(WindowPlace.left.frame(in: s, window: w).maxX == WindowPlace.right.frame(in: s, window: w).minX)
        #expect(WindowPlace.leftThird.frame(in: s, window: w).maxX == WindowPlace.middleThird.frame(in: s, window: w).minX)
        #expect(WindowPlace.middleThird.frame(in: s, window: w).maxX == WindowPlace.rightThird.frame(in: s, window: w).minX)
        #expect(WindowPlace.fill.frame(in: s, window: w) == s)
        #expect(WindowPlace.center.frame(in: s, window: w).size == w.size)
        for p in WindowPlace.allCases { #expect(s.contains(p.frame(in: s, window: w))) }
        #expect(WindowPlace.flip(CGRect(x: 5, y: 0, width: 10, height: 100), mainScreenHeight: 900) == CGRect(x: 5, y: 800, width: 10, height: 100))
    }

    @Test func renamePlansAndRefusesClashes() {
        var r = RenameRule(); r.find = "IMG_"; r.replace = "Trip "; r.numbered = true
        let p = Renamer.plan(["/a/IMG_x.JPG", "/a/IMG_y.JPG"], r, exists: { _ in false })
        #expect(p.entries.map(\.newName) == ["Trip x 01.JPG", "Trip y 02.JPG"] && p.ready)
        var same = RenameRule(); same.find = "[xy]"; same.replace = "z"; same.usesPattern = true
        #expect(!Renamer.plan(["/a/x.txt", "/a/y.txt"], same, exists: { _ in false }).ready)
        var taken = RenameRule(); taken.prefix = "b"
        #expect(Renamer.plan(["/a/x.txt"], taken, exists: { $0 == "/a/bx.txt" }).entries[0].problem != nil)
        var bad = RenameRule(); bad.find = "("; bad.usesPattern = true
        #expect(Renamer.plan(["/a/x.txt"], bad).problem != nil)
        var slash = RenameRule(); slash.prefix = "../"
        #expect(!Renamer.plan(["/a/x.txt"], slash, exists: { _ in false }).ready)
        #expect(!Renamer.plan(["/a/x.txt"], RenameRule()).ready)
    }

    @Test func renameAppliesAndUndoes() throws {
        let box = Sandbox()
        let a = box.file("x 01.txt", "one"), b = box.file("x 02.txt", "two")
        // 01 becomes 02 while 02 becomes 03, so neither can simply be moved first.
        var r = RenameRule(); r.find = " \\d+"; r.replace = ""; r.usesPattern = true; r.numbered = true; r.firstNumber = 2
        let done = try Renamer.apply(Renamer.plan([a, b], r))
        #expect(try String(contentsOfFile: box.home + "/x 02.txt", encoding: .utf8) == "one")
        #expect(try String(contentsOfFile: box.home + "/x 03.txt", encoding: .utf8) == "two")
        #expect(!box.exists(a))
        try Renamer.undo(done)
        #expect(try String(contentsOfFile: a, encoding: .utf8) == "one" && String(contentsOfFile: b, encoding: .utf8) == "two")
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.home).count == 2)
    }

    @Test func caseOnlyRenameWorks() throws {
        let box = Sandbox()
        let a = box.file("photo.txt")
        var r = RenameRule(); r.letterCase = .upper
        try Renamer.apply(Renamer.plan([a], r))
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.home) == ["PHOTO.txt"])
    }

    @Test func failedRenameLeavesEverythingAsItWas() throws {
        let box = Sandbox()
        let a = box.file("a.txt", "one"), b = box.file("b.txt", "two")
        var r = RenameRule(); r.prefix = "new "
        let plan = Renamer.plan([a, b], r)
        box.file("new b.txt", "appeared later")
        #expect(throws: (any Error).self) { try Renamer.apply(plan) }
        #expect(try String(contentsOfFile: a, encoding: .utf8) == "one" && String(contentsOfFile: b, encoding: .utf8) == "two")
        #expect(try String(contentsOfFile: box.home + "/new b.txt", encoding: .utf8) == "appeared later")
    }

    @Test func textTools() throws {
        #expect(try TextTool.minifyJSON.run(#"{ "b" : 1.10, "a": [ ], "s": "x: { y" }"#) == #"{"b":1.10,"a":[],"s":"x: { y"}"#)
        #expect(try TextTool.formatJSON.run(#"{"a":[1,2]}"#) == "{\n  \"a\": [\n    1,\n    2\n  ]\n}")
        #expect(throws: (any Error).self) { try TextTool.formatJSON.run("{a}") }
        #expect(try TextTool.decodeBase64.run(TextTool.encodeBase64.run("héllo 🐉")) == "héllo 🐉")
        #expect(try TextTool.decodeBase64.run("aGk") == "hi")
        #expect(throws: (any Error).self) { try TextTool.decodeBase64.run("***") }
        #expect(try TextTool.encodeURL.run("a b&c=é") == "a%20b%26c%3D%C3%A9")
        #expect(try TextTool.sha256.run("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(try TextTool.md5.run("abc") == "900150983cd24fb0d6963f7d28e17f72")
        #expect(try TextTool.timestamp.run("0", timeZone: TimeZone(identifier: "UTC")!) == "1970-01-01T00:00:00Z")
        #expect(throws: (any Error).self) { try TextTool.timestamp.run("soon") }
        #expect(try TextTool.uniqueLines.run("b\na\nb") == "b\na")
        #expect(Set(TextTool.groups.flatMap(\.1)) == Set(TextTool.allCases))
    }

    @Test func snippetsFillOnce() {
        let s = Snippet(title: "x", text: "{clipboard} on {date} {other}")
        let out = s.filled(date: Date(timeIntervalSince1970: 0), clipboard: "{date}", locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!)
        #expect(out == "{date} on 1 January 1970 {other}")
    }

    @Test func imageCopiesAreSmallerAndCarryNoLocation() throws {
        let box = Sandbox()
        let path = box.home + "/photo.jpg"
        let c = CGContext(data: nil, width: 800, height: 400, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        for i in 0..<400 { c.setFillColor(CGColor(red: CGFloat(i % 7) / 7, green: CGFloat(i % 5) / 5, blue: 0.4, alpha: 1)); c.fill(CGRect(x: i * 2, y: 0, width: 2, height: 400)) }
        let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(d, c.makeImage()!, [kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 51.5, kCGImagePropertyGPSLatitudeRef: "N"]] as CFDictionary)
        #expect(CGImageDestinationFinalize(d))
        func info(_ p: String) -> [CFString: Any] { CGImageSourceCopyPropertiesAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!, 0, nil) as! [CFString: Any] }
        #expect(info(path)[kCGImagePropertyGPSDictionary] != nil)
        let original = try Data(contentsOf: URL(fileURLWithPath: path))
        for f in ImageFormat.allCases {
            let r = try ImageConverter.convert(path, to: f, quality: 0.6, maxSide: 200)
            #expect(info(r.path)[kCGImagePropertyPixelWidth] as? Int == 200)
            #expect(info(r.path)[kCGImagePropertyGPSDictionary] == nil)
            #expect(r.path != path)
        }
        #expect(try ImageConverter.convert(path, to: .jpeg, quality: 0.6, maxSide: nil).path.hasSuffix("photo copy 2.jpg"))
        #expect(try Data(contentsOf: URL(fileURLWithPath: path)) == original)
        #expect(throws: (any Error).self) { try ImageConverter.convert(box.file("no.txt"), to: .png, quality: 1, maxSide: nil) }
    }

    @Test func portsParse() {
        let p = Ports.parse("p10\ncnode\nf3\nn127.0.0.1:3000\nf4\nn[::1]:3000\np11\ncMy\\x20App\nf1\nn*:8080\n")
        #expect(p == [ListeningPort(pid: 10, process: "node", port: 3000, open: false), ListeningPort(pid: 11, process: "My App", port: 8080, open: true)])
    }

    @Test func systemProgramsAreRecognised() {
        #expect(Ports.isSystem(path: "/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter"))
        #expect(Ports.isSystem(path: nil) && Ports.isSystem(path: "/usr/libexec/rapportd"))
        #expect(!Ports.isSystem(path: "/usr/local/bin/node") && !Ports.isSystem(path: "/opt/homebrew/bin/redis-server"))
    }

    @Test func breaksCountOnlyActiveTime() {
        var t = BreakTracker(); let start = Date(timeIntervalSince1970: 0)
        func at(_ m: Double, idle: Double = 0) -> Bool { t.update(now: start.addingTimeInterval(m * 60), idle: idle, every: 180) }
        #expect(!at(0) && !at(1) && !at(2) && at(3) && !at(4))
        #expect(!at(5, idle: 200) && t.active == 0)
        #expect(!at(60) && t.active == 0)
    }
}
