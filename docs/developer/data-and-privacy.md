# Data and privacy

Pyro keeps everything on the Mac. It contains no analytics, crash reporting, update check or account. There is no networking code: no `URLSession` and no sockets. You can check this with a search:

```bash
grep -rnE "URLSession|NWConnection|CFSocket" Sources
```

Two things can look like network use. Opening a website hands its address to the default browser. The website in `site/` looks up the newest release, but it is not part of the app.

## Files

Pyro writes to `~/Library/Application Support/Pyro`.

| File | Holds | Written when |
|---|---|---|
| `focus-history.json` | Finished sessions, and unfinished ones over a minute | A session ends |
| `focus-session.json` | The session in progress | It starts, pauses, resumes or ends, and at quit |
| `dragons.json` | Accessories seen and worn, treasure found, and sessions carried over from a cleared history | Any of those changes |
| `birthday.json` | Month, day, name, and which birthdays were celebrated | The settings change or a celebration plays |
| `routines.json` | Automations | They change or run |
| `launcher.json` | Sites, apps and folders | They change |
| `snippets.json` | Snippets | They change |
| `cleanup-history.json` | The last 200 cleanups, with paths and sizes | Something is removed or put back |
| `clipboard.json` | Copied text, **only** if **Keep after Pyro quits** is on | The clipboard changes |
| `*.unreadable-*.json` | A file Pyro could not read, kept instead of overwritten | Rarely |

Dates are stored as seconds since 1970. Files are readable text so that people can see what is kept.

Preferences are in `~/Library/Preferences/com.pyro.desktop.plist`. They hold choices only, apart from the dragon's name and position.

## What is sensitive

| Data | Handling |
|---|---|
| Copied text | Off until turned on, and in memory only by default. Skips items marked private by the types in `ClipboardHistory.privateTypes`. Saved history is not encrypted. |
| Key presses | While the keyboard is locked, `KeyboardLock` counts blocked presses and discards them. It never records which keys. At other times there is no key listener. Global shortcuts tell Pyro only about the registered combination. |
| Screen pictures | To read text, `ScreenTools` saves a temporary picture of the chosen area, reads it on the Mac and deletes it at once. |
| File names | Shown on screen. Only removed items are saved, in the cleanup history. |
| Birthday | Month and day. The year is never asked for. |
| Photo location | Left out of copies made on the Images page. |

Anyone who can use the Mac account can read these files, as with most apps.

## Reading protected places

With Full Disk Access, Pyro could read almost everything in the account. The code uses it only for scans the user starts, and for one check at launch and when a window opens: `Permissions.canReadProtectedFiles` tries to open a protected file and closes it without reading, because macOS offers no other way to ask.

## Commands Pyro runs

| Program | For |
|---|---|
| `screencapture` | Screenshots and reading text |
| `shortcuts` | Listing and running Apple shortcuts |
| `launchctl` | Listing and switching the user's startup items |
| `lsof` | Listing open ports |
| `ps` | Figures for processes owned by the system |
| `pmset` | Turning off the display |
| `defaults`, `killall` | Showing hidden files in Finder |
