import Foundation

/// Runs a system tool directly, without a shell, so nothing in an argument can be interpreted.
public enum Shell {
    public struct Output: Sendable { public var status: Int32; public var text: String; public var errorText: String }

    public static func run(_ tool: String, _ arguments: [String], timeout: TimeInterval = 15) -> Output? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = arguments
        let out = Pipe(), err = Pipe()
        p.standardOutput = out; p.standardError = err; p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
        // Drain both pipes at once; a full pipe would block the tool forever.
        var errData = Data()
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) { errData = err.fileHandleForReading.readDataToEndOfFile() }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        group.wait(); p.waitUntilExit(); killer.cancel()
        return Output(status: p.terminationStatus, text: String(decoding: data, as: UTF8.self), errorText: String(decoding: errData, as: UTF8.self))
    }
}
