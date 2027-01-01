import AppKit

// The main thread is the main actor; say so, so the app's classes can rely on it.
MainActor.assumeIsolated {
    // Keep native controls neutral inside Pyro only, so they suit every dragon's colours.
    UserDefaults.standard.set(-1, forKey: "AppleAccentColor")
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
