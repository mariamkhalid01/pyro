<img src="assets/readme-studio.svg" width="100%" alt="Pyro — project banner" />

# Pyro

[Install](#install) · [What it does](#what-it-does) · [Safe cleaning](#how-cleaning-stays-safe) · [Keyboard lock](#if-the-keyboard-is-locked)

A free utility app for Mac, with a small dragon who keeps you company. It cleans up safely, shows what your Mac is doing, helps you focus and puts everyday tools one shortcut away.

No account, no analytics, no network requests of its own, and no third-party code.

![The dragon page](docs/images/dragon.png)

## What it does

**Focus.** Timed sessions with labels, breaks, history and streaks. Optional reminders to step away.

**Dragon.** Lives on the desktop, reads while you work, naps when it is quiet and celebrates with you. Finished sessions unlock new colours and effects. You can resize it, send it behind your windows or hide it.

**Everyday**
- Command bar (⌃⌥Space) for every action, your sites and apps, snippets and quick sums
- Research launcher: type `gs sleep and memory` to search Google Scholar, or search several sources at once
- Clipboard history, off until you turn it on, which skips anything marked private
- Quick actions with your own shortcuts: screenshots, Finder, settings, keep awake, copy text from the screen, colour picker
- Automations: several steps in a row, run by hand, by shortcut, on a schedule or when a focus session ends
- Keyboard cleaning: blocks key presses while you wipe the keys

**Tools.** Window placement, text snippets, JSON and encoding tools, batch rename with preview and undo, smaller image copies without location data, and a list of open ports.

**Clean up.** Junk, storage map, large files, duplicates compared by content, app uninstaller, startup items, and a history you can restore from.

**System monitor.** Processor, memory pressure, disk, network, battery and the apps using the most, all read from macOS.

| | |
|---|---|
| ![Focus](docs/images/focus.png) | ![Windows](docs/images/windows.png) |

[What paid apps offer, and what Pyro builds or leaves out](docs/FEATURES.md)

## How cleaning stays safe

- Nothing is removed until you choose it and confirm.
- Files go to the Trash, not straight to deletion, and Cleanup history can put them back while they are still there. Emptying the Trash is the one permanent step, and it has its own warning.
- System folders are always refused. In your Library, only known caches, logs and similar leftovers are offered.
- Every file is checked again right before it moves, including for links that lead somewhere else.
- Scheduled cleaning is limited to files that are rebuilt by themselves, and you agree to it once for each routine.
- There is no "free up RAM" button, because that does not make a Mac faster.

## Install

Requires macOS 14 or later. To build it you need Apple's command line tools (`xcode-select --install`).

```bash
bash run-pyro.sh
```

To make a zip for Apple silicon and Intel Macs:

```bash
scripts/package.sh
```

Pyro is not signed with an Apple Developer ID yet. On another Mac, macOS will block the first launch until you allow it in System Settings → Privacy & Security. With a certificate, set `PYRO_SIGN_ID` before packaging. Notarizing is a separate step. Because local builds are not signed with a fixed identity, macOS may ask for permissions again after you rebuild.

## Permissions

All optional. Pyro tells you when something needs one.

| Permission | Used for |
|---|---|
| Accessibility | Locking the keyboard, moving windows, pasting for you |
| Screen Recording | Screenshots and copying text off the screen |
| Full Disk Access | Scanning protected places such as Safari's cache and the Trash |
| Notifications | Telling you when a session or routine ends |

## If the keyboard is locked

Click **Unlock**, hold **Esc** for 3 seconds, or press **⌃⌥⇧Esc**. It also unlocks when the time runs out, when the Mac sleeps and when Pyro quits. The power button and Touch ID are never blocked, so shut the Mac down before any wet cleaning.

## For developers

- `Sources/PyroCore`: logic with no interface, covered by tests
- `Sources/Pyro`: the app, in SwiftUI and AppKit
- `swift test` runs the tests. They only remove files in temporary folders. `PYRO_REAL_TRASH=1 swift test` adds one check against the real Trash, using a dummy file it makes itself.
- `scripts/snapshots.sh <folder>` draws every page to an image using made-up data.

Your data is in `~/Library/Application Support/Pyro`.

## Licence

[PolyForm Noncommercial 1.0.0](LICENSE). You may use, study, change and share Pyro for any noncommercial purpose. Selling it, or using it commercially, is not allowed without permission from Mariam Khalid.

---

Part of [Mariam Khalid's project studio](https://github.com/mariamkhalid01).
