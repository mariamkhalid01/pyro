import AppKit

// The main thread is the main actor; say so, so the app's classes can rely on it.
MainActor.assumeIsolated {
    // Use the orange system accent inside Pyro only, so native controls match the dragon.
    UserDefaults.standard.set(1, forKey: "AppleAccentColor")
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
