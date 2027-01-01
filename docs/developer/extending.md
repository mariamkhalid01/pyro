# Extending Pyro

Short recipes for common additions. Put rules in `PyroCore` with a test, and keep the interface thin.

## A quick action

Add one line to `QuickActions.all` in `Features/Actions/QuickAction.swift`:

```swift
.init(id: "finder.music", title: "Open Music folder", symbol: "music.note", group: .finder) { Finder.open("Music") },
```

It now appears in the command bar, the Quick actions page, shortcut settings and automations. Never change an existing id, because people's shortcuts and automations store it.

## A page

1. Add a case to `AppSection`, with its title and symbol.
2. Add it to the `sections` of a `Hub`.
3. Write the view in `Features/`, wrapped in `Page(title:subtitle:)`.
4. Add it to `SectionView` in `RootView.swift`. The compiler reminds you.
5. If it has state worth keeping while people switch pages, make an `@Observable` model and add it to `AppModel`.

For a long job, use `Scan` and cover all four of its states.

## A kind of junk

Add a `JunkSource` to `JunkCatalog.sources`. Before you do, ask:

- Is it rebuilt without the user noticing?
- Could anyone want it back?
- Does another tool need it while it is running?

If any answer is doubtful, leave `selectedByDefault` false. Add a test that builds the folder in a temporary home and checks both what is found and what is not. Do not change `SafetyPolicy` to make something removable without a very good reason. Its refusals are the product.

## A text tool

Add a case to `TextTool`, place it in `groups` and handle it in `run`. Throw `Problem` with a helpful sentence when the input is wrong.

## An automation step or trigger

Add a case to `RoutineStep` or `RoutineTrigger`, handle it in `Automations.perform` or call `fire` where the event happens, and give it an editor in `AutomationsView`. Older versions cannot read the new case, so note it in the release text.

## An accessory

1. Add a case to `Accessory`, with its place, price and words.
2. Draw it in `Finery`. Hats are drawn around the crown of the head, glasses around `pose.eyes`, and neckwear along `pose.neck`, so it fits all six pictures without further work.
3. Look at it in every pose. `PYRO_ART` exports them.
4. For the website, add it to the `wardrobe` list in `site/main.js`, with its pictures in `site/img/wear`.

Prices must go up in the order of the cases, because `DragonProgress.next` depends on it, and must differ from the prices of effects. Do not raise an existing price: people would lose something they had.

## A celebration

`CelebrationOverlay` accepts any `Celebration`, which is an id, a title and a message. Write a plan like `BirthdayPlan` that says when it is due and remembers what was celebrated, then have `Celebrations.check` ask it too. Keep the promises: once, never taking the keyboard, easy to dismiss.

## A saved record

Create a `JSONStore` with a new name. When you change a saved type later, make new fields optional or write a decoder that fills them in. Otherwise the old file cannot be read: it is set aside and the user starts empty.

## Before you open a pull request

- `swift test` passes.
- The page works at the smallest window size, in light and dark.
- Decorative pictures are hidden from VoiceOver and icon buttons have labels.
- Anything destructive goes through `Cleanup`.
- The user guide and [Features](features.md) say what changed.

By contributing you agree that your work is shared under the project's [licence](../../LICENSE).
