import AppKit
import PyroCore
import Vision

/// Reads text and colours off the screen. Everything happens on this Mac.
@MainActor
enum ScreenTools {
    static func copyText(_ m: AppModel) {
        guard Screenshot.allowed() else { return }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("pyro-text-\(UUID().uuidString).png")
        Task {
            let result = await Task.detached { () -> Result<String, Error>? in
                defer { try? FileManager.default.removeItem(at: file) }
                _ = Shell.run("/usr/sbin/screencapture", ["-i", "-x", file.path], timeout: 120)
                // No file means the person pressed Escape.
                guard FileManager.default.fileExists(atPath: file.path) else { return nil }
                return Result { try read(file) }
            }.value
            switch result {
            case nil: break
            case .success(let text)? where text.isEmpty: m.tell("No text found there.")
            case .success(let text)?: m.clipboard.copy(text); m.tell("Text copied.")
            case .failure(let e)?: Dialog.inform("Could not read the text", e.localizedDescription)
            }
        }
    }

    nonisolated static func read(_ file: URL) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(url: file).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    private static var sampler: NSColorSampler?
    static func pickColour(_ m: AppModel) {
        let s = NSColorSampler(); sampler = s
        s.show { color in
            MainActor.assumeIsolated {
                sampler = nil
                guard let c = color?.usingColorSpace(.sRGB) else { return }
                func byte(_ v: CGFloat) -> Int { Int((min(1, max(0, v)) * 255).rounded()) }
                let hex = String(format: "#%02X%02X%02X", byte(c.redComponent), byte(c.greenComponent), byte(c.blueComponent))
                m.clipboard.copy(hex); m.tell("\(hex) copied.")
            }
        }
    }
}
