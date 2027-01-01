# macOS integration

## Permissions

macOS guards sensitive abilities and asks the user about each one. All of these are optional in Pyro.

| Permission | Needed for | How Pyro checks | How Pyro asks |
|---|---|---|---|
| Accessibility | Keyboard cleaning, moving windows, pasting | `AXIsProcessTrusted()` | `AXIsProcessTrustedWithOptions` |
| Screen Recording | Screenshots, reading text | `CGPreflightScreenCaptureAccess()` | `CGRequestScreenCaptureAccess()` |
| Full Disk Access | Scanning protected folders | Tries to open a protected file, since there is no API | Opens System Settings |
| Files and folders | Desktop, Documents, Downloads, other disks | Not checked | macOS asks at first use, with the texts in `Info.plist` |
| Notifications | Session and automation alerts | When sending | At the first notification |

Permissions are refreshed whenever a Pyro window comes to the front.

**Permissions and signing.** macOS ties a permission to an app's signature. Builds without a Developer ID are signed **ad hoc**, which gives every build a new identity. That is why macOS may ask again after an update or rebuild, and why a switch can look on while having no effect. Removing Pyro from the list and adding it again fixes it. A Developer ID would solve this.

## No sandbox

Pyro cannot run in the App Sandbox. A sandboxed app cannot scan folders it was not given, send keys to other apps or control their windows. For the same reason it could not be on the Mac App Store in this form. The safety policy does the job of limiting what Pyro may remove.

## Windows

| Window | Type | Takes the keyboard |
|---|---|---|
| Main, Settings | `NSWindow` | Yes |
| Command bar | Non-activating `NSPanel` | Yes, without bringing Pyro forward |
| Dragon, speech bubble, timer | `DinoPanel` | Never |
| Arrival flight, fireworks | `DinoPanel` that ignores the mouse | Never |
| Celebration card, cleaning card | `DinoPanel` | Never, but their buttons can be clicked |

Panels join all spaces and can appear over full-screen apps. `LSUIElement` in `Info.plist` starts Pyro without a Dock icon.

## Background work

This is everything that runs while no window is open.

| Work | How often | When |
|---|---|---|
| Dragon movement | One short animation every 7 to 15 seconds | While the dragon is visible and Small movements is on |
| Dragon effect | Continuous light particles | Only if an effect is chosen |
| Focus timer | Once a second | During a session |
| Clipboard check | Every 0.7 seconds | If clipboard history is on |
| Break reminder | Every 30 seconds | If break reminders are on |
| Automation timer | Once, at the next due time | If a schedule is on |
| Birthday check | At launch, midnight, wake and clock changes | If a birthday is set |

The particles in Pyro's window stop while the window is covered or minimised. The system monitor samples only while its page is open.

## Notifications Pyro listens for

| Event | Response |
|---|---|
| `NSWorkspace.willSleepNotification` | Unlock the keyboard, hide the dragon |
| `NSWorkspace.didWakeNotification` | Show the dragon. Check the timer, automations and birthday. |
| `NSApplication.didChangeScreenParametersNotification` | Unlock the keyboard, end any celebration, bring the dragon back on screen |
| `NSCalendarDayChanged`, clock and time zone changes | Check the birthday |
| `NSWindow.didChangeOcclusionStateNotification` | Pause or resume particles |

## Limits set by macOS

- **Login items of other apps** cannot be listed or changed.
- **Startup items for all users** need an administrator. Pyro has no privileged helper, by choice.
- **Password fields** hide keys from every app, so the keyboard cannot be locked while one is active.
- **The power button and Touch ID** cannot be blocked.
- **Full Disk Access** cannot be requested with a prompt.
- **Clipboard changes** are not announced, so they have to be checked for.
- **Some apps** do not let their windows be moved, or have a minimum size.
- **Automations** run only while Pyro is open.

## Undocumented behaviour

Three places rely on something Apple does not document. If a macOS update breaks one, start here.

| Where | What | If it changes |
|---|---|---|
| `KeyboardLock` | Event type 14, used for media keys | Volume and brightness keys would get through |
| `Permissions` | The location of the TCC database | Full Disk Access would show as off |
| `Celebrations` | The `CGSSessionScreenIsLocked` key | A celebration could start while the screen is locked |

Links into System Settings (`x-apple.systempreferences:`) can also change between versions. At worst, System Settings opens on a different page.
