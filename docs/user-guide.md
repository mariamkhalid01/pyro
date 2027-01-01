# Pyro user guide

Pyro is a free Mac app with a small dragon who keeps you company while you work. It gathers tools that are usually scattered around your Mac: a focus timer, a command bar, clipboard history, file tools and a careful cleaner.

This guide is for people using Pyro. If you want to change how it works, read the [developer docs](developer/README.md).

- [Install Pyro](#install-pyro)
- [First launch](#first-launch)
- [Finding your way around](#finding-your-way-around)
- [Focus sessions](#focus-sessions)
- [Pyro and his wardrobe](#pyro-and-his-wardrobe)
- [Your birthday](#your-birthday)
- [Find and paste](#find-and-paste)
- [Shortcuts and automations](#shortcuts-and-automations)
- [Files and text](#files-and-text)
- [Clean up](#clean-up)
- [This Mac](#this-mac)
- [Cleaning the keyboard](#cleaning-the-keyboard)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Permissions](#permissions)
- [Settings](#settings)
- [Your data and privacy](#your-data-and-privacy)
- [When something goes wrong](#when-something-goes-wrong)
- [Uninstall Pyro](#uninstall-pyro)

## Install Pyro

You need **macOS 14 (Sonoma) or later**. The same download works on Macs with Apple silicon and with Intel processors. To see what you have, open the Apple menu and choose **About This Mac**.

1. Open the [Releases page](https://github.com/mariamkhalid01/pyro/releases) and download the file ending in `.dmg` from the newest release.
2. Open the downloaded file. A window appears with Pyro and a shortcut to your Applications folder.
3. Drag **Pyro** onto **Applications**.
4. Open Pyro from Applications.

### macOS will warn you the first time

The first time you open Pyro, macOS says it cannot check it for malicious software. This happens because Pyro is not **notarized**. Notarizing means sending an app to Apple for an automatic check, and it needs a paid developer account that this free project does not have. The warning means Apple has not checked Pyro. It does not mean that Apple found something.

If you are happy to open it:

**macOS 15 (Sequoia) and later**

1. Close the message.
2. Open **System Settings**, then **Privacy & Security**.
3. Scroll down to **Security**. Beside the line about Pyro, press **Open Anyway**.
4. Confirm, and enter your password if asked.

**macOS 14 (Sonoma)**

1. In Applications, hold **Control** and click Pyro.
2. Choose **Open**, then **Open** again.

You do this once for each version you install. Everything Pyro does can be read in its [source code](https://github.com/mariamkhalid01/pyro), and you can [build it yourself](developer/building-and-releasing.md) instead.

### Updating

Pyro does not update itself and never checks for updates, because it makes no network requests. Look at the Releases page now and then. To update, quit Pyro, drag the new version onto Applications and choose **Replace**. Your dragon, history and settings stay, because they are stored separately.

After an update macOS may ask for permissions again. If one is switched on in System Settings but Pyro says it is missing, see [When something goes wrong](#a-permission-is-on-but-pyro-says-it-is-off).

## First launch

![The welcome window](images/onboarding.webp)

A short welcome explains how Pyro behaves and offers two optional permissions. You can skip both. Then Pyro does three things:

- A dragon flies in and lands in the lower left corner of your screen.
- A small dragon appears in the **menu bar**, the strip along the top of the screen.
- The Pyro window opens.

Pyro shows in the Dock only while one of its windows is open. Closing the window does not quit it. To open the window again, click the menu bar dragon and choose **Open Pyro**, or open Pyro from Applications.

## Finding your way around

![The Home page](images/home.webp)

The sidebar has eight places. Some hold several related pages, shown as tabs across the top.

| Place | Pages |
|---|---|
| Home | Your day, your dragon and quick starts |
| Focus | Timer, streak and history |
| Pyro | Your dragon and his wardrobe |
| Find and paste | Launcher, Clipboard, Snippets |
| Shortcuts | Quick actions, Automations, Windows |
| Files and text | Rename files, Images, Text tools |
| Clean up | Junk cleaner, Large files, Duplicates, Uninstaller, Cleanup history |
| This Mac | System monitor, Storage map, Startup items, Open ports |

Press **⌘1** to **⌘8** to jump to a place while the window is open.

![The quick panel](images/quickpanel.webp)

**Click** the menu bar dragon for the quick panel, where you can start or pause a session. **Right-click** it for the plain menu. During a session the time left shows beside the icon.

## Focus sessions

![A session in progress](images/focus-running.webp)

Open **Focus**, type what you are working on if you like, choose a length and press **Start focus**. Your dragon picks up a book and a small timer appears beside it on the desktop.

While a session runs you can **Pause**, **End** or **Add 5 min**.

- **If you quit Pyro**, the session pauses. It is waiting, still paused, the next time you open Pyro.
- **If the Mac sleeps**, the clock keeps going, because it counts towards a real finishing time.
- **If you end early**, the time is kept in your history when you did at least a minute, but it does not count as a finished session.

When a session ends, the dragon celebrates, a sound plays and macOS shows a notification if you allow it. Every fourth finished session offers a longer break.

The page also shows today's total, your streak and the last 14 days. A streak counts days in a row with at least one finished session. Missing a day resets that number and nothing else.

Change lengths, the sound, automatic breaks and break reminders in **Settings, Focus**. **Break reminders** are for when you are not using the timer: Pyro suggests a pause after a stretch of time at the Mac. They are off until you turn them on.

## Pyro and his wardrobe

![Pyro in a wizard hat, glasses and a scarf](images/dragon.webp)

Pyro is with you from the start. As you finish focus sessions, he earns things to wear.

| Accessory | Finished sessions | Where it goes |
|---|---|---|
| Woolly scarf | 1 | Neck |
| Lucky sprout | 3 | Head |
| Reading glasses | 6 | Eyes |
| Bow tie | 10 | Neck |
| Wizard hat | 18 | Head |
| Sunglasses | 25 | Eyes |
| Golden crown | 50 | Head |
| Moonstone amulet | 100 | Neck |

Open **Pyro** and press something on the shelf to put it on him. Press it again to take it off. He can wear one thing in each place, so a hat, glasses and a scarf go together. He wears them everywhere: in the app, on your desktop and while he sleeps.

- **Something new** is marked with a dot beside **Pyro** in the sidebar.
- **Something you have not earned yet** is only an outline. Press it to see how many sessions are left.
- **Effects** such as embers, snow and stars arrive after 5, 15 and 35 sessions.
- **Treasure** is a set of eight small keepsakes, for things like your first session or focusing for an hour.

Nothing is ever taken away. Missing days does not matter, and clearing your focus history keeps everything Pyro has earned.

### The dragon on your desktop

| Do this | And this happens |
|---|---|
| Click | It says something |
| Double-click | It jumps |
| Drag | It moves, and stays where you put it |
| Right-click | A menu opens, with naps, summoning and hiding |

Name it, resize it, calm its movements or send it behind your windows from the **Pyro** page. To hide it, choose **Hide the dragon** in the menu bar. If you lose it, choose **Reset position**.

If **Reduce motion** is on in your Mac's Accessibility settings, the dragon stays still.

## Your birthday

![The birthday card](images/celebration.webp)

In **Settings, Birthday**, choose the month and day, and a name if you want one. Pyro does not ask for the year. On the day, your dragon flies across the screen and sets off fireworks for about 14 seconds.

- It happens **once** each birthday, even if you restart the Mac or change the time zone.
- It waits for a good moment: not during a focus session, not while the screen is locked and not while you are away.
- It never interrupts typing, and you can click through the fireworks. Press **Thank you** to end it early.
- If Pyro is not running that day, there is no celebration and it does not arrive late.
- People born on 29 February celebrate on 28 February in other years.

Press **Play the celebration** to see it at any time. That does not use up the real one. Turn off **Celebrate my birthday** if you would rather not.

With **Reduce motion** on, you see only the card.

## Find and paste

### The command bar

![The command bar](images/palette.webp)

Press **⌃⌥Space** (Control, Option and Space) in any app. Type a few letters of what you want, choose with the arrow keys and press **Return**. Press **Esc** to clear the text, and again to close.

It finds:

- every quick action, such as `keep awake` or `left half`
- your websites, apps and folders
- your snippets, which it pastes for you
- sums, such as `18% * 240`, which it copies
- searches, such as `gs sleep and memory` for Google Scholar

### Launcher

Add your own websites, apps, folders and searches, each with an optional **keyword**. For a search, put `{query}` in the address where your words should go. These come built in:

| Keyword | Searches | Keyword | Searches |
|---|---|---|---|
| `gs` | Google Scholar | `g` | Google |
| `pm` | PubMed | `d` | DuckDuckGo |
| `ax` | arXiv | `w` | Wikipedia |
| `ss` | Semantic Scholar | `gh` | GitHub |
| `yt` | YouTube | | |

**Research a topic** opens the same search on several sites at once. Searches open in your browser, so those sites receive what you typed, as they would if you went there yourself.

### Clipboard

Clipboard history is **off** until you turn it on. Then Pyro remembers the last 100 pieces of text you copy. Press **⌃⌥V** in any app to search and paste them.

- It remembers text only, not pictures or files.
- It skips anything a password manager marks as private. Not every app marks its passwords, so check yours before relying on this.
- It forgets everything when you quit Pyro, unless you choose **Keep after Pyro quits**. Kept history is an ordinary file on your Mac and is not encrypted.
- Pinned items stay when older ones drop off the list. They are forgotten at quit too, unless you chose to keep the history.

### Snippets

Save text you type often. Find it in the command bar by its name and press Return. Use `{date}`, `{time}` and `{clipboard}` to fill in today's date, the time or whatever you last copied.

Pyro needs Accessibility access to paste for you. Without it, clipboard items and snippets are copied, and you press **⌘V** yourself.

## Shortcuts and automations

### Quick actions

One-click jobs: screenshots, copying text out of a picture on screen, picking a colour, opening common folders, showing hidden files, ejecting disks and opening pages in System Settings. Click **Add shortcut** beside any of them to give it keys that work in every app.

**Keep awake** stops the Mac and its display from going to sleep, for a set time or until you turn it off. Closing a laptop's lid still puts it to sleep.

### Automations

![Automations](images/automations.webp)

An automation runs several steps in order. Steps can open apps and websites, start a focus session, wait, show a reminder, run one of Apple's shortcuts or clean up.

It can run when you press its button, with a keyboard shortcut, on a schedule, when Pyro opens, or when a focus session starts or ends. Start from one of the ready-made examples if you are not sure.

Schedules work only while Pyro is open. If the Mac was asleep at the time, the automation still runs as long as it is less than half an hour late.

A cleaning step that runs by itself can only remove caches, old logs and old temporary files. Pyro asks for your agreement when you turn it on, and every item can still be put back.

### Windows

![Window places](images/windows.webp)

Move the window you are using to half, a third or a quarter of the screen. Use the command bar, or give a place its own shortcut. **Put it back** returns the window to where it was. Moving other apps' windows needs Accessibility access.

## Files and text

### Rename files

![Renaming](images/rename.webp)

Drop files in, describe the change and check the new names before pressing **Rename**. Endings such as `.jpg` are never changed. If two files would get the same name, Pyro says so and renames nothing. **Undo** brings back the old names until you start another rename or quit.

### Images

![Images](images/images.webp)

Make smaller copies, or convert to JPEG, HEIC or PNG. Copies leave out hidden details such as where a photo was taken. Your originals stay as they are. Animated pictures are refused, because they would lose their movement.

### Text tools

Tidy JSON, encode and decode Base64 and web addresses, make SHA-256 and MD5 checksums, turn Unix times into dates, change capitals, and sort or join lines. Everything happens on your Mac.

## Clean up

![The junk cleaner](images/junk.webp)

### What Pyro promises

1. **It shows you every item first.** Nothing is removed until you choose it and confirm.
2. **It uses the Trash.** Items move there, and **Cleanup history** can put them back while they are still there.
3. **It refuses system files.** macOS folders are blocked in the code, along with your keychains, Mail, Messages, Photos libraries, iCloud Drive and device backups.
4. **It checks again at the last moment.** If something moved or changed since the scan, it is left alone.

Space is freed when the Trash is emptied, not before. Emptying the Trash is permanent. That is the only step that cannot be undone, and it has its own warning.

Pyro has no "free up memory" button. macOS fills spare memory on purpose, and clearing it makes a Mac slower, not faster.

### Junk cleaner

| Kind | What it is | Selected at first |
|---|---|---|
| App caches | Files apps saved to load faster. They are rebuilt when needed. | Yes |
| Browser caches | Saved copies of web pages. History, passwords and logins are not touched. | Yes |
| Old logs | Activity and crash records over a week old | Yes |
| Temporary files | Scratch files unchanged for over a week | Yes |
| Developer files | Build output and package downloads, slow to rebuild | No |
| Old installers | Disk images and installers in Downloads, over a month old | No |
| Trash | Things you already threw away | No |

Clearing caches rarely speeds up a Mac, and apps may open more slowly once while they rebuild them. It is useful when you are short of space.

If an item says **App is open**, quit that app first.

### Large files and duplicates

**Large files** lists files over 50 MB in your home folder. Filter by size, kind and when they last changed.

**Duplicates** compares the full contents of files over 1 MB, so two files match only if they are identical. Pyro always leaves at least one copy and compares them again just before removing anything.

Both leave out your Library, hidden folders, the insides of apps and files that are only in iCloud.

### Uninstaller

Choose an app to see it together with the files it left in your Library. Files that carry the app's own identifier are selected. Files that only share its name are listed apart as **Possibly related**, for you to check. Apps that came with macOS are not listed.

### Cleanup history

Everything Pyro removed, newest first. **Put back** returns items to where they came from. It never overwrites: if something else now has that name, the item stays in the Trash and Pyro tells you.

## This Mac

![The storage map](images/storage.webp)

- **System monitor** shows the processor, memory, disk, network and battery, and the apps using the most. It measures only while that page is open.
- **Storage map** measures a folder and shows what takes up the space. Click a folder to step inside.
- **Startup items** lists background helpers that start when you log in. You can turn your own on and off. Ones installed for everyone need an administrator, so Pyro only shows them.
- **Open ports** lists your programs that are waiting for network connections. It is mostly useful to developers.

## Cleaning the keyboard

Choose **Clean keyboard** to block key presses while you wipe the keys. It lasts a minute unless you change it in Settings.

**To unlock sooner**, do any of these:

- click **Unlock** on screen
- hold **Esc** for 3 seconds
- press **⌃⌥⇧Esc** (Control, Option, Shift and Esc)

It also unlocks when the time runs out, when the Mac sleeps and if Pyro quits or crashes. The trackpad keeps working. The power button and Touch ID are not blocked, so shut the Mac down before using any liquid.

## Keyboard shortcuts

These work in **every app**. Change them in **Settings, Shortcuts**.

| Keys | Does |
|---|---|
| ⌃⌥Space | Open the command bar |
| ⌃⌥V | Search clipboard history |

You can add your own for focus sessions, keyboard cleaning, window places, automations and every quick action.

These work **while a Pyro window is in front**.

| Keys | Does |
|---|---|
| ⌘1 to ⌘8 | Go to a place in the sidebar |
| ⌘K | Open the command bar |
| ⌘, | Settings |
| ⌘W | Close the window. Pyro keeps running. |
| ⌘Q | Quit Pyro |

## Permissions

macOS asks before an app can do certain things. Every permission is optional, and Pyro tells you when something needs one.

| Permission | What needs it | Without it |
|---|---|---|
| Accessibility | Keyboard cleaning, moving other apps' windows, pasting for you | Those do not work. Snippets and clipboard items are copied instead. |
| Screen Recording | Screenshots, copying text from the screen | Those do not work |
| Full Disk Access | Scanning places macOS protects, such as Safari's cache and the Trash | Pyro scans the rest and lists what it could not see |
| Notifications | Telling you when a session or automation ends | The dragon still tells you |
| Files and folders | Scanning Desktop, Documents and Downloads | Those folders are left out |

Turn them on in **Settings, Access**, or in **System Settings, Privacy & Security**. You may need to quit and reopen Pyro afterwards.

**Full Disk Access is powerful.** It lets an app read nearly everything in your account, including mail and messages. Pyro uses it only for the scans you start. Leave it off if you are not sure; the cleaner still works.

## Settings

Open them with **⌘,** or from the menu bar.

- **General**: dark, light or automatic appearance, opening at login, matching the dragon's colours, and a button that shows your data
- **Focus**: lengths, sound, automatic breaks, break reminders and clearing your history
- **Shortcuts**: the main shortcuts and how long the keyboard stays locked
- **Birthday**: your date, your name and a preview
- **Access**: permissions

## Your data and privacy

Pyro has no account, no analytics and no tracking. It makes no network requests of its own. When you open a website or search from Pyro, your browser does that.

What you save stays in one folder, `~/Library/Application Support/Pyro`. To see it, press **Show in Finder** in **Settings, General**. Anyone who can use your Mac account can read it.

## When something goes wrong

### Pyro will not open

See [the first-launch warning](#macos-will-warn-you-the-first-time). If macOS says Pyro **is damaged**, the download was probably incomplete: put it in the Trash and download it again.

### I cannot find Pyro

Look for the dragon in the menu bar. On a full menu bar, or a Mac with a camera notch, macOS can hide icons. Open Pyro from Applications instead.

### A permission is on but Pyro says it is off

This can happen after an update, because macOS treats an app without an Apple developer signature as new each time.

1. Open **System Settings, Privacy & Security** and the permission in question.
2. Select Pyro and press **−** to remove it.
3. Press **+**, choose Pyro in Applications and switch it on.
4. Quit Pyro and open it again.

### A shortcut does nothing

If there is a warning triangle beside it in Settings, another app already uses those keys. Choose different ones.

### The keyboard will not lock

Pyro needs Accessibility access. It also refuses while a password field is active, because macOS protects those keys from every app. Click somewhere else and try again.

### The cleaner says some folders are private

Turn on Full Disk Access and reopen Pyro, or carry on without them.

### I cleaned something I need

Open **Clean up**, then **History**, and press **Put back**. If that fails, open the Trash and drag the item out to where it belongs. Once the Trash is emptied, only a backup can help.

### The total is smaller than what macOS reports

Pyro counts only the folders it can read. macOS also counts the system, other users, snapshots and files it will remove by itself.

### My birthday passed without fireworks

Check that Pyro was open that day, that the date is right and that **Celebrate my birthday** is on. It also waits while a focus session is running.

### Something else

[Report it on GitHub](https://github.com/mariamkhalid01/pyro/issues). Say which version of Pyro and macOS you have and what you did. Issues are public, so check screenshots for anything private.

## Uninstall Pyro

1. In **Settings, General**, turn off **Open Pyro at login** if it is on.
2. Quit Pyro from its menu bar menu.
3. Drag Pyro from Applications to the Trash.

That leaves your history and your dragon’s wardrobe in case you come back. To remove those too, choose **Go, Go to Folder** in Finder and put each of these in the Trash:

```
~/Library/Application Support/Pyro
~/Library/Preferences/com.pyro.desktop.plist
```

Removing the first one deletes your history and everything Pyro has earned for good once you empty the Trash. You can also remove Pyro from the lists in **System Settings, Privacy & Security**.
