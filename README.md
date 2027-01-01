# Pyro

[Install](#install) · [What it does](#what-it-does) · [Safe cleaning](#how-cleaning-stays-safe) · [User guide](docs/user-guide.md) · [Website](https://pyro-dragon.vercel.app)

A free utility app for Mac, with a small dragon who keeps you company. It cleans up safely, shows what your Mac is doing, helps you focus and puts everyday tools one shortcut away.

No account, no analytics, no network requests of its own, and no third-party code.

![Pyro's Home page](docs/images/home.webp)

## Install

Needs macOS 14 or later, on Apple silicon or Intel.

1. Download the `.dmg` from the [latest release](https://github.com/mariamkhalid01/pyro/releases/latest) and open it.
2. Drag Pyro onto Applications, then open it from there.

macOS will warn you the first time, because Pyro is not signed with an Apple Developer ID or notarized. [How to open it, and what the warning means](docs/user-guide.md#macos-will-warn-you-the-first-time). You can also [build it yourself](#for-developers).

## What it does

**Focus.** Timed sessions with labels, breaks, history and streaks. Optional reminders to step away.

**Dragons.** Ember lives on your desktop, reads while you work and naps when it is quiet. Finish focus sessions to hatch five more, each with its own colours, landscape and manners. The app dresses to match. Missing a day costs you nothing.

**Birthdays.** Tell Pyro the day and your dragon puts on fireworks, once, without getting in your way.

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
| ![The dragon collection](docs/images/dragon.webp) | ![A focus session](docs/images/focus-running.webp) |

[What paid apps offer, and what Pyro builds or leaves out](docs/FEATURES.md)

## How cleaning stays safe

- Nothing is removed until you choose it and confirm.
- Files go to the Trash, not straight to deletion, and Cleanup history can put them back while they are still there. Emptying the Trash is the one permanent step, and it has its own warning.
- System folders are always refused. In your Library, only known caches, logs and similar leftovers are offered.
- Every file is checked again right before it moves, including for links that lead somewhere else.
- Scheduled cleaning is limited to files that are rebuilt by themselves, and you agree to it once for each routine.
- There is no "free up RAM" button, because that does not make a Mac faster.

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

To build and open Pyro you need Apple's command line tools (`xcode-select --install`).

```bash
bash run-pyro.sh
```

`Sources/PyroCore` holds the rules and is covered by tests. `Sources/Pyro` is the app, in SwiftUI and AppKit. The [developer docs](docs/developer/README.md) explain the architecture, every feature, releasing and how to extend Pyro.

Your data is in `~/Library/Application Support/Pyro`.

## Licence

[PolyForm Noncommercial 1.0.0](LICENSE). You may use, study, change and share Pyro for any noncommercial purpose. Selling it, or using it commercially, is not allowed without permission from Mariam Khalid.

---

Part of [Mariam Khalid's project studio](https://github.com/mariamkhalid01).
