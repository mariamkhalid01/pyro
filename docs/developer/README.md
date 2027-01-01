# Pyro for developers

These pages explain how Pyro is built, for someone who can program but may be new to Mac apps. To learn how to use Pyro, read the [user guide](../user-guide.md).

| Page | Read it to learn |
|---|---|
| [Architecture](architecture.md) | The parts of Pyro, how they talk to each other, and what happens from launch to quit |
| [Codebase](codebase.md) | What each folder and file is for |
| [Features](features.md) | How every feature works, with the files and system APIs behind it |
| [macOS integration](macos-integration.md) | Permissions, windows, background work, and what macOS does not allow |
| [Data and privacy](data-and-privacy.md) | What is saved, where, and what never leaves the Mac |
| [Building and releasing](building-and-releasing.md) | Setup, commands, the disk image, signing and notarizing |
| [Testing and troubleshooting](testing-and-troubleshooting.md) | Tests, debugging aids and common problems |
| [Extending Pyro](extending.md) | Recipes for adding a page, an action, a dragon and more |
| [QA report for 2.0](qa-report-2.0.md) | What was tested, the results, and what was not tested |

## Overview

Pyro is a native Mac app written in Swift. It lives in the menu bar, draws a dragon on the desktop and opens a window for its tools.

| | |
|---|---|
| Language | Swift, built in Swift 5 mode |
| Interface | SwiftUI for pages, AppKit for windows, menus and the desktop dragon |
| Build system | Swift Package Manager. There is no Xcode project. |
| Third-party code | None |
| Runs on | macOS 14 or later, Apple silicon and Intel |
| Sandbox | Not sandboxed, because a sandboxed app could not scan folders, move other apps' windows or block keys |
| Version | In `Info.plist`, which everything else reads |

### Principles

1. **Files are safe.** Every removal passes one checker, uses the Trash, is confirmed and is recorded.
2. **Nothing is faked.** Every number comes from macOS or from the user's own history. When something cannot be measured, Pyro says so.
3. **Logic is separate from interface.** Rules live in `PyroCore`, where tests can reach them.
4. **Quiet when unused.** Work happens when someone is looking or has asked for it.
5. **No servers.** Pyro makes no network requests.

### Start here

```bash
git clone https://github.com/mariamkhalid01/pyro.git
```

```bash
cd pyro && bash run-pyro.sh
```

That builds Pyro and opens it. Then read `Sources/Pyro/App/AppDelegate.swift` and `Sources/Pyro/App/AppModel.swift`. Together they are about 200 lines and lead to everything else.

### Words used in these pages

| Word | Meaning |
|---|---|
| **AppKit** | Apple's older interface framework. It gives full control of windows and menus. |
| **SwiftUI** | Apple's newer interface framework. You describe what a screen shows and it redraws when data changes. |
| **Bundle** | An app is a folder ending in `.app`, holding the program, its pictures and its `Info.plist`. |
| **Panel** | A light window, often floating. Pyro's dragon is one. |
| **Main actor** | Swift's name for code that runs on the main thread, where all interface work must happen. |
| **TCC** | The part of macOS that asks whether an app may use your files, screen or keyboard. |
| **Notarizing** | Sending an app to Apple for an automatic malware check. |
