import Foundation

/// Saves one Codable value as a JSON file.
///
/// Writes are atomic. A file that cannot be decoded is moved aside rather than overwritten,
/// so a bug or a downgrade never destroys someone's data.
public final class JSONStore<Value: Codable> {
    public let url: URL

    public init(url: URL) { self.url = url }

    public convenience init(name: String, directory: URL = PyroPaths.support) {
        self.init(url: directory.appendingPathComponent(name + ".json"))
    }

    public func load() -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try Self.decoder.decode(Value.self, from: data)
        } catch {
            let aside = url.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
            return nil
        }
    }

    @discardableResult
    public func save(_ value: Value) -> Bool {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Self.encoder.encode(value).write(to: url, options: .atomic)
            return true
        } catch {
            NSLog("Pyro could not save %@: %@", url.lastPathComponent, error.localizedDescription)
            return false
        }
    }

    public func clear() { try? FileManager.default.removeItem(at: url) }

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .secondsSince1970
        return e
    }
    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .secondsSince1970
        return d
    }
}

public enum PyroPaths {
    /// `~/Library/Application Support/Pyro`, or `PYRO_DATA_DIR` when set for development.
    public static var support: URL {
        if let custom = ProcessInfo.processInfo.environment["PYRO_DATA_DIR"], !custom.isEmpty {
            return URL(fileURLWithPath: custom, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Pyro", isDirectory: true)
    }
}
