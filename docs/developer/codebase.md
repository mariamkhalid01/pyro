# Codebase

```
Package.swift            Targets and the minimum macOS version
Info.plist               Name, version and permission texts for the app bundle
run-pyro.sh              Build and open
Resources/AppIcon.png    The icon, drawn by scripts/make-icon.swift
Sources/PyroCore/        Rules, with no interface
Sources/Pyro/            The app
Tests/PyroCoreTests/     Tests for PyroCore
scripts/                 Bundling, packaging, pictures
site/                    The website: plain HTML, CSS and JavaScript
docs/                    These pages and the user guide
.github/workflows/       Tests and releases
```

## Sources/PyroCore

| Folder | Contents |
|---|---|
| `Apps/` | `AppInventory`: installed apps and the files that belong to them |
| `Automation/` | `Routine`, its steps, triggers and schedule arithmetic |
| `Cleaner/` | `SafetyPolicy` (what may be removed), `JunkCatalog` (where to look), `JunkScanner`, and `Remover` with `Restorer` and `CleanupRecord` |
| `Companion/` | `Dragon.swift` (accessories, effects, progress, treasure, mood) and `Celebration.swift` (yearly dates and the birthday plan) |
| `Files/` | `FileWalker`: fast folder walking that never follows links or leaves the disk |
| `Focus/` | `FocusEngine` (timer rules), `FocusStats` (streaks and totals), `BreakTracker` |
| `Launcher/` | `LauncherItem`, `Matcher` (fuzzy search), `Calculator`, `ClipboardHistory` |
| `Monitor/` | `SystemSampler` (processor, memory, network, battery) and `ProcessSampler` |
| `Storage/` | `StorageMap`, `LargeFiles`, `Duplicates` |
| `Support/` | `JSONStore`, `PyroPaths`, `HoldDetector` |
| `System/` | `Shell` (runs system tools) and `StartupItems` |
| `Tools/` | `Renamer`, `ImageConverter`, `TextTool`, `Snippet`, `Ports`, `WindowPlace` |

## Sources/Pyro

| Folder | Contents |
|---|---|
| `main.swift` | Starts the app |
| `App/` | `AppDelegate`, `AppModel`, `Prefs`, `Permissions`, `Notifier`, `Scan`, and `Snapshots` (debug builds only) |
| `Shell/` | `AppSection` (pages and sidebar groups), `RootView`, `Windows`, `MainMenu`, `StatusItem` |
| `Design/` | `Design` (colours, type, shared components) and `LairScene` (the landscape and particles) |
| `Character/` | The dragon: `CompanionController`, `DinoPanel`, `DinoView`, `DragonArt`, `Finery` (the accessories), `LivingDragon`, `DragonKeeper`, `Theme`, `TimerCard`, `CleaningCard` |
| `Services/` | `HotKeys`, `Clipboard`, `KeyboardLock`, `KeepAwake`, `BreakReminder`, `PositionStore`, and `Summon` (the arrival flight) |
| `Features/` | One folder for each feature, holding its page and its model |
| `Art/` | The dragon pictures |

Some names begin with `Dino` because the character started as a dinosaur. They are kept so that saved positions and settings keep working.

## Design components

Use these instead of new styles, so pages stay consistent. All are in `Design/Design.swift`.

| Component | Use |
|---|---|
| `Design.accent`, `.text`, `.soft`, `.ground`, `.deep`, `.lift` | Colours, which follow the dragon and the appearance |
| `Design.title(_:)` | Large headings only |
| `Page` | The frame of every page, with a title, a subtitle and optional buttons |
| `RowGroup` | A group of rows |
| `.buttonStyle(.ember)` | The one main action on a page |
| `LairScene`, `Motes` | Pyro's landscape and its drifting sparks |
| `DragonImage`, `LivingDragon` | Pyro, still or moving, in whatever he is wearing |

## Conventions

- A comment says why, not what.
- Text on screen is plain British English in sentence case.
- Anything that changes the interface is marked `@MainActor`.
- Motion is switched off when the Mac's Reduce motion setting is on.
- Decorative pictures are hidden from VoiceOver, and icon-only buttons have labels.
