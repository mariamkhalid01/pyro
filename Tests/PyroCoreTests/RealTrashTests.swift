import Foundation
import Testing
@testable import PyroCore

/// Uses the real Trash, on one dummy file it creates itself. Only runs when asked: `PYRO_REAL_TRASH=1 swift test`.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["PYRO_REAL_TRASH"] != nil)) struct RealTrashTests {
    @Test func roundTrip() throws {
        let folder = URL(fileURLWithPath: FileManager.default.currentDirectoryPath + "/.build/trash-check-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("dummy.txt")
        try Data("dummy".utf8).write(to: file)
        let outcome = Remover().moveToTrash([RemovalRequest(path: file.path, bytes: 5, scope: .chosen)])
        #expect(outcome.failed.isEmpty && outcome.removed.count == 1)
        #expect(!FileManager.default.fileExists(atPath: file.path))
        let inTrash = try #require(outcome.removed.first?.trashed)
        #expect(FileManager.default.fileExists(atPath: inTrash))
        try Restorer.restore(outcome.removed[0])
        #expect(try String(contentsOf: file, encoding: .utf8) == "dummy")
        #expect(!FileManager.default.fileExists(atPath: inTrash))
    }
}
