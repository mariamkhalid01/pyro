# Architecture

## Two targets

`Package.swift` defines two parts and a set of tests.

```mermaid
flowchart TD
    App["Pyro<br/>windows, pages, dragon, system services"] --> Core["PyroCore<br/>rules and calculations, no interface"]
    Tests["PyroCoreTests"] --> Core
    App --> Mac["macOS frameworks"]
    Core --> Mac
```

`PyroCore` decides things: which files may be removed, when a session ends, what Pyro has earned. It never shows anything. `Pyro` shows things and talks to macOS. The dependency goes one way, and the compiler enforces it.

The rule of thumb: if a mistake in it could lose a file or count something wrongly, it belongs in `PyroCore` with a test.

## The main objects

```mermaid
flowchart TD
    D[AppDelegate] --> M[AppModel]
    D --> W[Windows]
    D --> S[StatusItem]
    W --> R["RootView and SettingsView"]
    R -. reads .-> M
    S -. reads .-> M
    M --> F[FocusController]
    M --> C[CompanionController]
    M --> K[DragonKeeper]
    M --> B[Celebrations]
    M --> A[Automations]
    M --> U[Cleanup]
    M --> O["Page models<br/>JunkModel, StorageModel, …"]
```

| Object | Responsibility |
|---|---|
| `AppDelegate` | Starts and stops everything. Passes on sleep, wake and display changes. |
| `AppModel` | Owns one of each feature object and connects them. The only place where features meet. |
| `Windows` | Creates the main and settings windows, and shows the Dock icon only while one is open |
| `StatusItem` | The menu bar icon, its quick panel and its menu |
| `CompanionController` | The desktop dragon, its speech bubble, timer card and arrival flight |
| `FocusController` | Runs `FocusEngine` against the real clock and saves it |
| `DragonKeeper` | What Pyro has earned and what he is wearing |
| `Celebrations` | When a birthday celebration may start |
| `Automations` | Saved routines, their schedule and running them |
| `Cleanup` | The only way any page removes files |
| `Wardrobe` | What Pyro has on right now. It is a shared singleton, so that AppKit drawing can read it too. Only `DragonKeeper` changes it. |

## How parts communicate

Features do not know about each other. There are three channels.

**1. Views read state.** Model classes are marked `@Observable`. A SwiftUI view that reads a property is redrawn when it changes. Views get the model with `@Environment(AppModel.self)`.

**2. Callbacks go up to `AppModel`.** When a session ends, `FocusController` calls `onFinish`. `AppModel.finished(_:)` then plays the sound, makes the dragon celebrate, posts a notification and starts matching automations. `FocusController` knows nothing about the dragon.

**3. Actions are shared by name.** `QuickActions.all(_:)` lists every one-step action with an id such as `window.left`. The command bar, the Quick actions page, global shortcuts and automations all run actions from that list, so a new action appears in all four.

Example, a finished focus session:

```mermaid
sequenceDiagram
    participant T as Timer
    participant F as FocusController
    participant M as AppModel
    participant C as Companion
    participant A as Automations
    T->>F: tick()
    F->>F: engine.finishIfDue, save record
    F->>M: onFinish(record)
    M->>C: celebrate("We did it! Again?")
    M->>M: send a notification
    M->>A: fire(.focusFinished)
```

## Life of the app

**Launch**, in `applicationDidFinishLaunching`:

1. Register default preferences and apply the appearance and colours.
2. Create `AppModel`. This loads saved data. A focus session whose end passed while Pyro was closed is dropped without being counted.
3. Create the windows object, menus and menu bar icon.
4. Switch on shortcuts, automations, the dragon, break reminders and celebrations.
5. On the very first run, open the window with the welcome. Otherwise stay in the menu bar.

**While running**, Pyro waits for events. See [what runs in the background](macos-integration.md#background-work).

**Sleep and wake.** Before sleep the keyboard is unlocked and the dragon is hidden. On wake, the timer, automations and birthday each check what they missed.

**Quit**, in `applicationWillTerminate`: unlock the keyboard, let the Mac sleep again, close any celebration, pause and save the session, and save the dragon's position.

## State and saving

There are two kinds of saved state.

- **Preferences** are small choices such as the timer length. They live in `UserDefaults`, with every key listed in `App/Prefs.swift`.
- **Records** are things people would miss, such as focus history. Each is a JSON file handled by `JSONStore`.

`JSONStore` writes a whole new file and swaps it in, so a crash cannot leave half a file. If a file cannot be read, it is renamed with `unreadable` in its name instead of being overwritten. See [Data and privacy](data-and-privacy.md) for the full list.

Scan results are never saved.

## Long jobs

Scans run through `Scan<Value>` in `App/Scan.swift`. It starts the work off the main thread, passes back progress about ten times a second, and supports stopping. A page shows one of four states: `idle`, `running`, `done` or `failed`. Scanners check `Task.isCancelled` as they go and return `nil` when stopped.

Scans belong to the page models in `AppModel`, not to the views. That is why a scan keeps going when you switch pages.

## Removing files

This path matters most, so it is narrow on purpose.

```mermaid
flowchart LR
    P[A page] --> C["Cleanup<br/>asks for confirmation"]
    A["Automation<br/>agreed to beforehand"] --> C
    C --> R[Remover]
    R --> S{"SafetyPolicy<br/>checks each item"}
    S -- allowed --> T[Trash]
    S -- refused --> X[Reported as left alone]
    T --> H[CleanupRecord saved]
    H --> B["Restorer puts it back"]
```

The check happens inside `Remover`, immediately before each item moves. No page can skip it. Details are under [Clean up](features.md#clean-up).

## Design decisions

| Decision | Why |
|---|---|
| Plain SwiftPM, no Xcode project | Builds with Apple's free command line tools, and there is no project file to conflict |
| AppKit for windows and the dragon | SwiftUI windows cannot be floating, transparent and unable to take the keyboard in the way the dragon needs |
| `launchctl`, `lsof`, `screencapture` and `shortcuts` are run as programs | They are the supported way to do those jobs. `Shell.run` starts them directly without a shell, so nothing in an argument can be interpreted as a command. |
| A session stores its end time, not a countdown | The time left stays right after sleep or a slow moment |
| Rewards are stored apart from focus history | Clearing one must not take away the other |
