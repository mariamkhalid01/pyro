<img src="assets/readme-studio.svg" width="100%" alt="Pyro — project banner" />

# Pyro

[Run locally](#run) · [Cleaning mode](#cleaning-mode) · [Roadmap](#development-roadmap)

A lightweight illustrated dragon companion for macOS, combining productivity, personality and automation.

## v0.12 — Stage 4: Keyboard cleaning

- Animated right-to-left summoning entrance and bottom-left landing.
- Illustrated red dragon, reading and sleeping poses, and smooth state crossfades.
- Draggable companion and Pomodoro card; focus/break sessions, pause, resume, cancel and local daily counter.
- Ember, gold, cream and dark charcoal theme across custom cards and speech bubbles. System menus and permission dialogs keep their native macOS appearance.
- Keyboard cleaning: an opt-in session event tap blocks ordinary keyboard events for up to 60 seconds. Mouse and trackpad remain available. No keystroke contents are stored.
- No microphone, camera, network requests or third-party dependencies.

## Run

Requires macOS 13+ and Swift 5.9+ (Xcode command-line tools). Quit any older version of Pyro first.

```bash
bash run-pyro.sh
```

The script builds a release executable, bundles it into `.build/Pyro.app`, applies an ad-hoc signature and opens it. Keep the project path stable for permissions. Rebuilding may require granting permissions again. No Developer ID signature or notarization yet.

## Cleaning mode

1. Right-click Pyro or open the menu bar icon; choose **Clean keyboard…**.
2. Confirm the session. On first use, grant Accessibility permission in System Settings > Privacy & Security > Accessibility; retry after granting it. Input Monitoring may also be needed depending on macOS configuration.
3. A maintenance card appears. Use the mouse to click **Unlock keyboard**, choose **Unlock keyboard** from the menu bar, or press **Control + Option + Shift + Esc**. A one-shot 60-second timer also ends the lock. Test each recovery route before cleaning.
4. Pyro releases the event tap on unlock, sleep, display changes, tap-disable events and normal termination. If interception fails, Pyro does not claim that it has locked the keyboard.

This is not a security lock. Power/Touch ID, special hardware buttons, secure input, login windows and system-reserved commands may bypass session event interception. Do not use it as a substitute for shutting down a laptop before wet cleaning. If permission cannot be granted, do not attempt to clean while relying on this tool.

## Development roadmap

1. Foundation — implemented.
2. Character and personality — implemented.
3. Pomodoro — implemented.
3.5. Dragon animation polish — ongoing.
4. Keyboard cleaning — implemented in source; native acceptance testing required.
5. Research and custom workspace launchers — planned.
6. Settings, packaging and performance measurements — planned.
7. Optional collectibles, costumes and extra utilities — future.

## Architecture and status

Swift/AppKit, SwiftUI, Core Animation, Core Graphics, Swift Package Manager and bundled PNG artwork. The event tap is created only while cleaning; there is no permanent keyboard listener. Nap mode suspends recurring character updates, but an active Pomodoro may still update. The app stays resident in memory. No actual CPU, energy or RAM benchmark is claimed. Native macOS build and real-device safety tests are required; no license selected yet.

---

Part of [Mariam Khalid's project studio](https://github.com/mariamkhalid01).
