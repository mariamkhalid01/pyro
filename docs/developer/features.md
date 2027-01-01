# Features

For each feature: what it does, how it works, where it is and what it depends on. Paths are relative to `Sources/`.

- [Navigation and windows](#navigation-and-windows)
- [Focus timer](#focus-timer)
- [Break reminders](#break-reminders)
- [Desktop dragon](#desktop-dragon)
- [Dragon collection](#dragon-collection)
- [Birthday celebration](#birthday-celebration)
- [Command bar](#command-bar)
- [Launcher](#launcher)
- [Clipboard history](#clipboard-history)
- [Snippets](#snippets)
- [Global shortcuts](#global-shortcuts)
- [Quick actions](#quick-actions)
- [Automations](#automations)
- [Window placement](#window-placement)
- [Rename files](#rename-files)
- [Images](#images)
- [Text tools](#text-tools)
- [Clean up](#clean-up)
- [System monitor](#system-monitor)
- [Storage map](#storage-map)
- [Startup items](#startup-items)
- [Open ports](#open-ports)
- [Keyboard cleaning](#keyboard-cleaning)
- [Keep awake](#keep-awake)
- [Settings and welcome](#settings-and-welcome)

## Navigation and windows

**Files:** `Pyro/Shell/`, `Pyro/Design/Design.swift`

`AppSection` lists all 21 pages. `Hub` groups them into the eight places in the sidebar. `AppModel.section` holds the page on screen, and `AppModel.open(_:)` returns to the last page used in a place. `SectionView` turns a section into a view.

`Windows` makes each window once and keeps it. When a window opens, Pyro calls `NSApp.setActivationPolicy(.regular)` to gain a Dock icon. When the last one closes it goes back to `.accessory`.

## Focus timer

**Files:** `PyroCore/Focus/FocusEngine.swift`, `FocusStats.swift`, `Pyro/Features/Focus/`, `Pyro/Character/TimerCard.swift`

`FocusEngine` is a value with no clock of its own. Every method takes the time as a parameter, so tests can move time freely. A running session stores a `deadline`. A paused one stores `pausedRemaining`.

```
start ──► running ──► finished (recorded as completed)
            │  ▲
      pause │  │ resume
            ▼  │
          paused ──► cancelled (recorded as not completed)
```

`FocusController` ticks once a second while a session runs, just after each whole second so the display never skips. With no session there is no timer.

- Sessions under a minute that were ended early are not recorded.
- Starting a new session ends the old one and records it.
- `suspendForQuit()` pauses and saves, so the next launch finds the session paused.
- After a crash there was no pause. If the deadline has passed by the next launch, `discardIfStale` drops the session without counting it.

`FocusStats` works out totals and streaks from the records each time. Today not being done yet does not break a streak.

## Break reminders

**Files:** `PyroCore/Focus/BreakTracker.swift`, `Pyro/Services/BreakReminder.swift`

Off by default. Every 30 seconds it asks macOS how long ago the last input was, through `CGEventSource.secondsSinceLastEventType`. That gives a time only, not what was pressed. Being away for two minutes counts as a break. It is silent during focus sessions.

## Desktop dragon

**Files:** `Pyro/Character/`, `Pyro/Services/Summon.swift`, `PositionStore.swift`

The dragon is a `DinoPanel`, a clear window that can never take the keyboard and appears on every space. `DinoView` draws it with Core Animation: a picture layer plus a particle layer. Poses change with the mood and the session.

Movements are short animations separated by rests of 7 to 15 seconds, not a constant loop. After about 90 quiet seconds it falls asleep. All movement stops when the dragon is hidden or Reduce motion is on.

`DragonArt` draws accessories on top of the pictures in `Art/`, which never change. `Pose` in `Finery.swift` says where the head, eyes and neck are in each picture, and `Finery` draws each accessory there. Neckwear goes on first, then the parts of Pyro in front of his neck, then glasses, then the hat. Results are cached.

A dressed picture has a margin of 30% on every side, so that a tall hat is not cut off. `DragonImage` and `DinoView` size Pyro by the plain picture and let the margin hang over, so a hat never makes him smaller. The desktop panel is a little taller than he is for the same reason.

`DragonEntrance` in `Summon.swift` is the arrival flight, a single path across the screen in a window that lets clicks through.

## Accessories

**Files:** `PyroCore/Companion/Dragon.swift`, `Pyro/Character/DragonKeeper.swift`, `Finery.swift`, `Pyro/Features/Dragon/DragonView.swift`

`Accessory` holds each item's price in sessions, its place and its words. `DragonProgress` answers questions about a number of sessions: what is earned, what is next, how close it is.

`DragonRecord` is what gets saved:

- `worn`: what Pyro has on. `putOn` removes whatever was in the same place.
- `seen`: accessories you have been shown. One that is earned but not seen is **new**, which shows a dot in the sidebar until you put it on or leave the page.
- `carried`: sessions removed from the history that still count. `DragonKeeper.clearHistory()` sets it before clearing.
- `treasure`: keepsakes found. `Treasure.earned` works them out from the history after each session and cleanup, and they are stored here so that clearing a history loses none.

Reading a record skips anything missing or unknown instead of failing, so a file from an older or newer version keeps the sessions it counted. Old sessions count towards accessories.

## Birthday celebration

**Files:** `PyroCore/Companion/Celebration.swift`, `Pyro/Features/Celebrations/`

| Part | Job |
|---|---|
| `YearlyDate` | A month and day. 29 February falls on the 28th in other years. |
| `BirthdayPlan` | Date, name, whether it is on, and which birthdays were celebrated |
| `Celebrations` | Chooses the moment |
| `CelebrationOverlay` | Draws it |

`Celebrations.check()` runs six seconds after launch, at midnight, after waking, and when the clock or time zone changes. If it is the day but the moment is wrong, it looks again every 30 seconds. The moment is wrong while a session runs, the keyboard or screen is locked, or there has been no input for two minutes.

Celebrated birthdays are stored as `year-month-day` keys in a set. Flying west, so that the day comes round again, does not repeat it. Changing the clock does not block next year's.

Two panels are shown. The sky lets every click through. The card has one button. Neither can become the key window, so typing continues wherever it was. Rockets are particle emitters that are scheduled ahead of time. With Reduce motion on, only the card appears.

Another yearly event would need its own plan and words. The overlay takes any `Celebration`.

## Command bar

**Files:** `Pyro/Features/Palette/Palette.swift`, `PyroCore/Launcher/Launcher.swift`

A borderless panel marked `.nonactivatingPanel`, so it can take typing without bringing Pyro forward. The app underneath stays in front, which is why window commands act on the right window.

For each query it combines, in order:

1. A sum, from `Calculator`, a small parser written for this. It never runs text as code.
2. A launcher keyword such as `gs`, from `Matcher.keyword`.
3. Actions, links and snippets, ranked by `Matcher.score`. Letters must appear in order, and whole words and word starts score higher.
4. Web searches, if nothing else was obvious.

It hides before running a choice, so the app underneath has focus again.

## Launcher

**Files:** `PyroCore/Launcher/Launcher.swift`, `Pyro/Features/Launcher/LauncherView.swift`

`LauncherItem.url(query:)` escapes the search words, then accepts only `http` and `https` addresses with a host. An item cannot be used to open another kind of address.

## Clipboard history

**Files:** `PyroCore/Launcher/ClipboardHistory.swift`, `Pyro/Services/Clipboard.swift`, `Pyro/Features/Clipboard/`

macOS does not announce clipboard changes, so while this is on, Pyro checks a counter (`NSPasteboard.changeCount`) every 0.7 seconds. It reads the contents only when the counter moves. Whatever was copied before it was switched on is ignored.

- Keeps 100 items plus pinned ones, and ignores anything over 200,000 bytes.
- Skips items carrying a marker in `privateTypes`. That is a convention that password managers follow, not something macOS enforces.

`paste(_:)` copies the text, then sends ⌘V with `CGEvent`. Without Accessibility access it only copies.

## Snippets

**Files:** `PyroCore/Tools/Snippet.swift`, `Pyro/Features/Tools/SnippetsView.swift`

`Snippet.filled` replaces `{date}`, `{time}` and `{clipboard}` in one pass, so copied text that happens to contain `{date}` is not changed. Snippets do not expand as you type, because that would mean reading every key press.

## Global shortcuts

**File:** `Pyro/Services/HotKeys.swift`

Uses Carbon's `RegisterEventHotKey`. It is old but still supported, needs no permission, and tells Pyro only about the combinations it registered. A shortcut must include Control, Option or Command. If another app holds it, the name is added to `unavailable` and a warning shows. Shortcuts run actions by id.

## Quick actions

**Files:** `Pyro/Features/Actions/`, `Pyro/Features/Tools/ScreenTools.swift`

`QuickActions.all(_:)` builds the list. Most entries are one line. Notable ones:

- **Screenshots** run `/usr/sbin/screencapture`. Pyro first checks `CGPreflightScreenCaptureAccess`, because without permission the tool quietly captures only the wallpaper.
- **Copy text from the screen** reads a temporary picture with the Vision framework, on the Mac.
- **Pick a colour** uses `NSColorSampler`, which needs no permission.
- **Show hidden files** changes a Finder preference and restarts Finder.

## Automations

**Files:** `PyroCore/Automation/Routine.swift`, `Pyro/Features/Automations/`

In code an automation is a `Routine`: a name, a `RoutineTrigger` and a list of `RoutineStep`. One runs at a time and the rest queue.

Instead of checking the clock all the time, `schedule()` sets one timer for the next due routine. Timers do not fire during sleep, so `check()` also runs on wake. `isDue` allows a lateness of 30 minutes.

Safety rules:

- A cleaning step may only use `RoutineStep.cleanable`: app caches, browser caches, old logs and temporary files. It is filtered again when it runs, so an edited file cannot add more.
- Turning on a routine that cleans by itself asks for agreement first.
- Apps that are open are skipped.
- A routine triggered by focus starting may not start focus, which would loop for ever.

## Window placement

**Files:** `PyroCore/Tools/WindowPlace.swift`, `Pyro/Features/Tools/WindowMover.swift`

`WindowPlace` holds each place as fractions of the screen. `WindowMover` finds the front app's focused window through the Accessibility API and sets its position and size. It sets the size twice, because some apps limit it to what fits at the old position. A one-second limit on messages stops a frozen app from freezing Pyro. Some apps have a minimum size or refuse to be moved.

AppKit measures from the bottom left of the main screen, and Accessibility from the top left. `WindowPlace.flip` converts.

## Rename files

**Files:** `PyroCore/Tools/Renamer.swift`, `Pyro/Features/Tools/RenameView.swift`

`plan` works out every new name and its problems without touching a file. `apply` refuses a plan that has any problem. Files move through temporary names first, so two files can swap names. If one move fails, all earlier ones are undone.

## Images

**Files:** `PyroCore/Tools/ImageConverter.swift`, `Pyro/Features/Tools/ImagesView.swift`

Uses ImageIO. The copy is made from the decoded picture, so location and camera details are not carried over, while rotation is applied and the colour profile kept. Transparent areas become white in a JPEG. Copies get a free name and never overwrite.

## Text tools

**Files:** `PyroCore/Tools/TextTool.swift`, `Pyro/Features/Tools/TextToolsView.swift`

Each tool is a case of `TextTool` with one `run` method. JSON is checked by the system parser but laid out by Pyro, because re-encoding would reorder keys and change numbers.

## Clean up

**Files:** `PyroCore/Cleaner/`, `PyroCore/Storage/`, `PyroCore/Apps/`, `Pyro/Features/Cleaner/`, `Pyro/Features/Storage/`

### The safety policy

`SafetyPolicy` judges every removal. It has two entrances:

- `check(_:inside:)` for things the junk cleaner found. The item must really be inside the folder it was found in.
- `checkUserChoice(_:)` for things a person picked. The item must be in the home folder, or be an app in `/Applications`.

Both then refuse:

| Refused | Examples |
|---|---|
| System folders | `/System`, `/Library`, `/usr`, `/bin`, `/etc`, `/opt` |
| Private data | Keychains, Mail, Messages, Safari, Photos, iCloud Drive, Calendars, Contacts, device backups, `.ssh`, `.gnupg` |
| Any folder that contains one of those | Your whole Library |
| Main folders themselves | Desktop, Documents, Downloads, and everything directly inside `~/Library` |
| Photo libraries | Any `.photoslibrary`, or anything inside one |
| Mounted disks | Anything on a different volume from its parent folder |

Paths are resolved with `realpath` first, so a link in a parent folder cannot lead out. The item itself is not resolved: removing a link removes the link and not what it points to. Names are compared without regard to capitals, because Mac disks usually ignore them.

The check and the removal are separate steps, so in theory something could change between them. They run one after the other for each item, which makes that window very small but not zero.

### Junk cleaner

`JunkCatalog` is the complete list of places it looks. `JunkScanner` measures them. Links, sockets and Apple's own caches are skipped. Items belonging to open apps are marked and not selected.

| Kind | Where | Rule |
|---|---|---|
| App caches | `~/Library/Caches` | Each folder, apart from Apple's |
| Browser caches | Nine browsers inside `~/Library/Caches` | Each item |
| Logs | `~/Library/Logs` | Unchanged for 7 days |
| Temporary | The user's temporary folder | Unchanged for 7 days |
| Developer | Xcode, npm, Gradle and package tools | Each item |
| Installers | `~/Downloads` | `.dmg`, `.pkg`, `.mpkg` and `.xip`, unchanged for 30 days |
| Trash | `~/.Trash` | Each item |

### Large files and duplicates

`LargeFileFinder` lists files over 50 MB and the page filters them. `DuplicateFinder` narrows down in three steps: same length, same first 64 KB, same SHA-256 of the whole file. Hard links to one file are not duplicates. `confirm` reads the files again just before removal and needs an identical copy that is staying.

### Uninstaller

`AppInventory.leftovers` looks in known Library folders. A file is **certain** if it is named with the app's bundle identifier, and **possible** if it only shares the app's name or is a group container, which several apps can share. If another installed app has the same identifier, or a longer one that starts the same way, its files are left out.

### Removing, recording and restoring

`Cleanup` asks for confirmation, runs `Remover` off the main thread and saves a `CleanupRecord`. In confirmation dialogs Return does not trigger the destructive button. `Restorer` moves items back and never overwrites. Emptying the Trash is a separate call that accepts only paths inside `~/.Trash`.

## System monitor

**Files:** `PyroCore/Monitor/`, `Pyro/Features/Monitor/`

| Figure | Source |
|---|---|
| Processor | `host_statistics`, comparing two readings |
| Memory | `host_statistics64`, with the same sum Activity Monitor calls Memory Used |
| Memory pressure | `kern.memorystatus_vm_pressure_level` |
| Network | `sysctl` interface counters, leaving out VPN tunnels so traffic is not counted twice |
| Battery | IOKit |
| Your apps | `proc_pid_rusage` for each process, with helpers added to their app |
| System processes | `ps`, because macOS does not let an app read them directly |

`MonitorModel` samples every two seconds, and only while a page has called `watch`.

## Storage map

**Files:** `PyroCore/Storage/StorageMap.swift`, `Pyro/Features/Storage/StorageView.swift`

`FileWalker` walks the folder with `fts`, counting space used on disk rather than file length. Hard links count once. Other disks are not entered. Folders that macOS keeps private are listed and not guessed at.

## Startup items

**Files:** `PyroCore/System/StartupItems.swift`, `Pyro/Features/Storage/StartupView.swift`

Reads the property lists in the `LaunchAgents` and `LaunchDaemons` folders. The user's own can be switched with `launchctl enable` and `disable`. The file is not changed, so this can be undone. Login items added in System Settings cannot be listed by another app, so the page links there.

## Open ports

**Files:** `PyroCore/Tools/Ports.swift`, `Pyro/Features/Tools/PortsView.swift`

Runs `lsof` and reads its machine-readable output. Programs in system folders, and any that cannot be identified, are marked as part of macOS and cannot be quit from here.

## Keyboard cleaning

**Files:** `Pyro/Services/KeyboardLock.swift`, `PyroCore/Support/HoldDetector.swift`, `Pyro/Character/CleaningCard.swift`

An event tap (`CGEvent.tapCreate`) receives key events before other apps and discards them. It needs Accessibility access. It will not start while a password field is active, because macOS hides those keys from taps and the lock would be false.

It always fails open. The tap belongs to Pyro's process, so if Pyro quits or crashes the keyboard works at once. It also ends when time runs out, when the Mac sleeps, when displays change, and if macOS disables the tap.

## Keep awake

**File:** `Pyro/Services/KeepAwake.swift`

Takes an IOKit power assertion, as Apple's `caffeinate` does. macOS releases it if Pyro quits.

## Settings and welcome

**Files:** `Pyro/Features/Settings/SettingsView.swift`, `Pyro/Features/Onboarding/OnboardingView.swift`, `Pyro/App/Permissions.swift`

Settings are bound straight to `UserDefaults` through `@AppStorage`, using the keys in `Prefs.Key`. Opening at login uses `SMAppService`. The welcome shows until `onboarded` is set.
