# Testing and troubleshooting

## Automatic tests

```bash
swift test
```

| File | Covers |
|---|---|
| `CleanerTests` | Safety policy, junk rules, removing and restoring, app leftovers |
| `StorageTests` | Walking folders, storage map, large files, duplicates |
| `FocusTests` | Timer, streaks, break tracking, saving |
| `DragonTests` | Accessories, treasure, yearly dates and birthdays |
| `RoutineTests` | Schedules, validation, what may be cleaned |
| `LauncherTests` | Search, keywords, calculator, clipboard history |
| `ToolTests` | Rename, images, text tools, snippets, ports, window places |
| `MonitorTests` | System readings |
| `RealTrashTests` | The real Trash, skipped unless asked for |

Tests remove files only inside temporary folders. One test uses the real Trash, with a dummy file that it makes, moves and restores:

```bash
PYRO_REAL_TRASH=1 swift test
```

There are no automatic tests for the interface. Check it by looking, as below.

## Looking at pages

```bash
scripts/snapshots.sh ~/Desktop/pyro-pictures home,focus,dragon
```

This draws pages with made-up data and quits. Leave out the page names to draw all of them. The monitor, uninstaller, startup and ports pages show your real Mac, so look before you share them.

Debug builds also read these variables:

| Variable | Effect |
|---|---|
| `PYRO_DATA_DIR` | Use another data folder. Works in release builds too. |
| `PYRO_SNAPSHOTS` | Folder to draw pages into |
| `PYRO_SECTIONS` | Which pages to draw |
| `PYRO_SCAN` | Folder for the scanning pages to use |
| `PYRO_CLICK` | Where a rehearsal clicks, as `x,y` from the top left, separated by spaces |
| `PYRO_SMALL` | Draw pages at the smallest window size |
| `PYRO_LIGHT` | Draw in light appearance |
| `PYRO_ART` | Also export Pyro, his accessories and the landscape |
| `PYRO_REHEARSE` | Run the real app, photograph a birthday if one is due, try accessories on, photograph the desktop dragon, then quit |

## Checks by hand before a release

Use a packaged build, not a debug one.

1. Open the disk image, drag Pyro to Applications and open it.
2. Start a session, pause, quit, reopen and resume.
3. Open the command bar over another app and run something.
4. Lock the keyboard and unlock it in each of the three ways.
5. Move another app's window, then put it back.
6. Clean one harmless file and restore it from history.
7. Play the birthday celebration while typing in another app.
8. Check light appearance, Reduce motion and the smallest window size.

## Common problems when developing

| Problem | Cause and fix |
|---|---|
| A permission is on but Pyro says it is off | The rebuilt app has a new signature. Remove Pyro from the list, add it again and reopen it. |
| Notifications never appear | `swift run` has no bundle. Use `run-pyro.sh`. |
| Changes do not show | The old copy is still running. Quit it from the menu bar. |
| Dragon pictures are missing | The program was copied without its bundle. Use `scripts/bundle.sh`. |
| A scan leaves out folders | They are protected. See the notice on the page, or give Full Disk Access. |
| `swift test` cannot find `Testing` | The command line tools are too old. Update them in System Settings. |
| The release workflow stops at the version check | The tag does not match `Info.plist` |

To start fresh without losing your own data, point Pyro at an empty folder:

```bash
PYRO_DATA_DIR="$(mktemp -d)" .build/Pyro.app/Contents/MacOS/Pyro
```

Preferences are still shared, because they belong to the bundle identifier.

To read Pyro's own messages:

```bash
log show --last 10m --predicate 'process == "Pyro"'
```
