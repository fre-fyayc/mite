# Architecture

mite menu is one SwiftPM executable target (`MiteMenu`) built on AppKit. There is no SwiftUI and no Xcode project.

## Layers

Dependencies point down only.

```text
main.swift (AppController)  menu, status item, dialogs, timers, async orchestration
MainMenu.swift              main menu (Edit shortcuts reach text fields only through it)
StartReminder.swift         morning reminder: first log-on time, the question, the handled day
GlobalShortcut.swift        Control-Option-M opens the menu (Carbon hot key, no permission needed)
GeneralPane.swift           Settings tab: Open at Login (SMAppService) and the shortcut
UI/                         design tokens and shared components (see design/DESIGN-SYSTEM.md)
SettingsWindow.swift        Settings window, one toolbar tab per SettingsPane
ConnectionPane.swift, PairsPane.swift, WorkingTimePane.swift   the tabs; changes apply at once
AddPairPopover.swift        the Pairs tab's add popover
NotePrompt.swift            note dialog
        │
        ▼
WorkdayDifference.swift     DayEntries, WorkdayDifference: unbooked time from plain values
WorkTimes.swift             the day's start, breaks, and end as a note; TimesLog: which days mite has
StatusText.swift            the menu-bar text: h:mm, overtime amount
PairList.swift              move, remove, and rename on the list of pairs
Workday.swift               Workday clock value, WorkdayMath rules, WorkdayFile, WorkdayStore
FavoritesStore.swift        AppConfig and its JSON file
MiteClient.swift            mite HTTP API, TrackerSnapshot, TodayEntry, MinuteRounding
Keychain.swift              API key
```

Everything below the line is Foundation only and compiles without AppKit. `Checks/workday-check.swift` compiles
those files on their own with `swiftc` (see the first line of the file) and checks the rules. Run it after every
change to them.

## Rules

- **Rules live in values, not in the controller.** Working-time and difference rules are pure functions or values
  in `Workday.swift` and `WorkdayDifference.swift` that take `now` and a `Calendar`. `AppController` collects the
  current state, asks those values, and renders the answer. New rules go in that layer, with a check.
- **One path for changes to mite.** Every action that changes the project timer runs through
  `AppController.performTrackingChange`. It sets the busy state, runs the change, reloads today's entries (or an
  earlier day's, for the difference), shows the timer the change returns, and handles errors.
- **The times go their own way.** `AppController.syncTimes` writes the times entry. It never touches the project timer,
  runs quietly, and retries on the 30-second poll until `TimesLog` has no unsent day.
- **Epochs guard async results.** `trackerEpoch`, `todayEpoch`, and `pastEpoch` count requests. A result whose epoch
  is stale is dropped.
- **Loaded lists know their day.** `DayEntries` holds the entries, the day they belong to, and the loading state.
  `todayList` is today's list, `pastList` the earlier day's list while an old clock is on screen.

## Review aids

`MiteMenu --snapshot-settings <folder>` writes every Settings tab in light and dark as PNG and quits. It uses sample
pairs in `<folder>/config-*` (via `FavoritesStore.directoryOverride`), never the real config file.

## Storage

- `~/.config/mite-menu/config.json` (`FavoritesStore`): account, pairs, settings.
- `workday.json` next to it (`WorkdayStore`): the working-time clock, written atomically.
- `times.json` next to it (`TimesLogStore`): the last 14 days' times, their mite entry, and what mite has.
- Keychain: the API key.
- `UserDefaults`: first log-on of the day and the morning reminder's handled day.

## Seams

`MiteTransport` sends one request to mite. The app uses `URLSessionTransport`; `Checks/workday-check.swift` uses a
`ScriptedTransport` that replays answers and records each call, so start, finish, the difference, and errors are
checked without the network.
