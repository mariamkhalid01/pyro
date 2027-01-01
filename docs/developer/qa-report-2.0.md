# QA report for 2.0

What was tested before 2.0, what happened, and what nobody has tested yet.

**Tested on:** one Apple silicon MacBook with 8 GB of memory and macOS 15.6, on 1 January 2027. No other Mac was available.

**Short version:** the core of the app works and the disk image installs. The app is not signed by Apple, so macOS warns on first launch. Several features that need permissions or other people's apps were checked only in code. They are listed under [Not tested](#not-tested), and should be tried before a public release.

## Automatic tests

`PYRO_REAL_TRASH=1 swift test`: **86 of 86 passed.** They cover the cleaner's safety rules, scanning, duplicates, the timer, accessories, treasure, birthdays, schedules, renaming, images and text tools. One of them moves a dummy file to the real Trash and puts it back.

There are no automatic interface tests.

## The app

"Live" means done in the running app. "Drawn" means the page was rendered with sample data and looked at. "Tests" means covered by the automatic tests.

| Area | How | Result |
|---|---|---|
| Welcome, three steps | Live | Pass |
| All eight places in the sidebar | Live | Pass |
| Every page in dark appearance | Drawn | Pass |
| Light appearance, all pages except the monitor, uninstaller, startup, ports and text tools | Drawn | Pass |
| Smallest window (832 by 593) | Live | Two layout faults, fixed |
| Window size kept after reopening | Live | Pass |
| Start, pause, resume and end a session | Live | Pass |
| Quit during a session, then reopen | Live | Pass. It comes back paused with the same time left. |
| Sessions under a minute are not recorded | Live | Pass |
| Settings switches | Live | Hard to read in a background window, fixed |
| Command bar search and calculator | Tests, drawn | Pass |
| Rename, images, text tools | Tests, drawn | Pass |

## Pyro and birthday

| Check | How | Result |
|---|---|---|
| Accessories arrive at 1, 3, 6, 10, 18, 25, 50 and 100 sessions | Tests | Pass |
| All eight accessories on all six pictures of Pyro | Drawn | Pass |
| Putting on, swapping and taking off by clicking | Live, sample data | Pass. The choice is saved. |
| A hat on the desktop dragon, with and without the timer | Live, sample data | Pass, not cut off |
| The wardrobe at the smallest window size | Drawn | Names were squeezed, fixed |
| A record saved when there were several dragons | Tests, live | Pass. Sessions and treasure are kept. |
| Accessories are kept after history is cleared | Tests | Pass |
| Treasure is kept after history is cleared | Tests | Fault found, fixed |
| Birthday starts by itself, once | Live, sample date | Pass. Began about 6 seconds after launch and ended about 14 seconds later. |
| Birthday does not take the keyboard or block clicks | Live, sample date | Pass |
| Play the celebration from Settings | Live | Pass. Its windows close afterwards. |
| 29 February birthdays | Tests | Pass |

## Cleaner

| Check | How | Result |
|---|---|---|
| System files, apps and whole personal folders are refused | Tests | Pass |
| Links that lead outside an allowed folder are refused | Tests | Pass |
| Scan of a real Mac | Live | Pass. Developer files and old installers were left unticked. |
| Folders macOS protects | Live | Pass. Pyro named the two it could not read and did not guess their size. |
| Confirmation before removing | Live | Pass. It shows the count and size. Cancel removed nothing. |
| Move to Trash and put back | Tests, real Trash | Pass with a dummy file |

No real junk was removed during testing.

## Speed and memory

Measured on the release build, over 10 to 20 seconds each. Processor use is a share of one core. These are single readings on one Mac, not promises.

| Situation | Processor | Memory footprint |
|---|---|---|
| Dragon on the desktop, no window | under 0.1% | 21 MB |
| Session running, desktop card only | 0.8% | 18 MB |
| Session running, Focus page open | 2.9% (35% before the fix) | 39 MB |
| Home open, live figures updating | 4.1% | 43 MB |
| Birthday celebration | 0.8% | 51 MB |

The first row was measured again after accessories were added. The others are from just before.

Fireworks and sparks are drawn by macOS itself, and that work is not counted here.

## Installing

| Check | Result |
|---|---|
| Disk image opens, with the app, an Applications link and a first launch note | Pass |
| Checksum file matches | Pass |
| App contains Apple silicon and Intel code, for macOS 14 or later | Pass |
| Copied to Applications and launched there | Pass |
| Only Apple's own libraries are used | Pass |
| Gatekeeper, for a downloaded copy | **Rejected, as expected.** The app is signed ad hoc, not by a registered developer, and is not notarized. |

## Website

| Check | Result |
|---|---|
| 1440 by 900 and 375 by 812 in a desktop browser | Pass, nothing overflows |
| All images load | Pass |
| Dressing Pyro: put on, swap and take off, on every picture of him | Pass |
| Install button before a release exists | Pass. It shows what to expect, and the site says the first version is not out yet. |
| Version and download link from a real release | Not testable until the first release is published |

## Faults found and fixed

| Fault | Fix |
|---|---|
| The Focus page used 35% of a core during a session, redrawing the ring 60 times a second | The ring now moves once a second |
| At the smallest size, the Focus page spilled over the sidebar | The ring shrinks when space is short |
| At the smallest size, "Call to the desktop" was cut off | The button moves below |
| Switches that were on looked off when the window was in the background | Pyro draws its own, and VoiceOver can read their names |
| At the smallest size, accessory names were broken in the middle | The shelf uses two rows |
| Clearing history would have taken treasure away | Treasure is saved with the accessories |
| The app file contained the folder path of whoever built it | Removed |

## Known limitations

- **macOS warns on first launch.** Fixing this needs a paid Apple Developer account. See [Building and releasing](building-and-releasing.md).
- **Permissions may need to be given again after an update**, for the same reason.
- **A focus session started once without a clear cause**, just after the Focus page was opened from the menu. Three further tries, two of them after a fresh launch, did not repeat it. The page puts the cursor in the label field, where Return starts a session, so a stray Return is possible but not proven.
- Pyro cannot work while the Mac is asleep, and does not update itself.

## Not tested

- An Intel Mac, and macOS 14 or 26
- First launch of a downloaded copy through **Open Anyway**, by hand
- Locking the keyboard
- Moving other apps' windows
- Pasting from clipboard history and snippets into another app
- Reading text from the screen
- Turning startup items on or off, and opening at login
- Scheduled automations firing at their time
- Reduce Motion in the running app, and VoiceOver by ear
- Signing and notarizing, and the GitHub release workflow
- The website in Safari and on a real phone
