# Architecture review, 2026-12-18

Survey of mite-menu at `310b403`. No CLAUDE.md, ARCHITECTURE.md, ADRs, or fix log existed.

| File | Lines |
|---|---|
| Sources/MiteMenu/main.swift | 1,242 |
| Sources/MiteMenu/SettingsWindow.swift | 471 |
| Sources/MiteMenu/MiteClient.swift | 440 |
| Sources/MiteMenu/Workday.swift | 410 |
| Checks/workday-check.swift | 320 |

The good part: `Workday` / `WorkdayMath` / `WorkdayFile` are already pure values with a check script
(`Checks/workday-check.swift`) that compiles without AppKit. The friction is everything that sits between
those values and the menu: `AppController` in `main.swift` is a god object (≈25 stored properties, ≈75 methods)
that holds network orchestration, two entry caches, the morning reminder, the Stop dialog, and menu rendering.
The last five commits all touched `main.swift` and `Workday.swift` together.

## Tracking change runner  [Strong]

Files: Sources/MiteMenu/main.swift (startSavedPair, resumeEntry, pauseTimer, finishTimer, pauseWorkday, resumeProjectTimer, finishProjectTimer, writeDifference)
Signal: main.swift over 1,000 lines; same pattern copied 8 times.
Problem: every timer action repeats the same 15-line tail: `beginTrackingChange()`, run a client call,
reload today, hop to main, `applyToday`, set `tracker`, `isBusy = false`, `updateStatusItem()`, catch → `failTracking`.
"Finish or pause depending on round-up" is also copied between `finishTimer` and `finishProjectTimer`.
Adding the lunch-break or Stop features meant editing several of these copies; forgetting `isBusy = false`
in one leaves the menu stuck on "…".
Proposal:
```swift
/// Runs one change against mite, then reloads today and leaves the busy state.
/// `body` returns the tracker to show afterwards (nil = no timer running).
private func performTrackingChange(
    then after: (() -> Void)? = nil,
    _ body: @escaping (MiteClient) async throws -> TrackerSnapshot?
)

extension MiteClient {
    /// Finish with round-up when an increment is set, otherwise pause.
    func stop(_ running: TrackerSnapshot, roundUpTo increment: Int) async throws
}
```
Benefits: locality (busy/epoch/refresh handling lives in one place); each action shrinks to its mite call.
About 150 lines leave main.swift.
Proof of same behavior: `workday-check` passes; manual run of start, resume, pause, finish, pause working time,
resume working time, Stop, Stop-and-add with the real app. Diff review that each call site keeps its
`today` error handling (most use `try?`, `finishProjectTimer` uses `try` — keep that).
Plan: 1) add `MiteClient.stop(_:roundUpTo:)` and use it in both places; 2) add `performTrackingChange` and move
the five simple callers; 3) move `resumeProjectTimer`, `finishProjectTimer`.

## Day entries and the difference  [Strong]

Files: Sources/MiteMenu/main.swift (12 properties `today*`/`past*`, `todayIsCurrent`, `entriesForDifference`,
`differenceIsLoaded`, `differenceError`, `currentGapMinutes`, `stopAndAddOffer`)
Signal: pure logic inside the app controller that the check script cannot compile.
Problem: "which entries does the difference use, are they loaded, what is the gap" is decided from two parallel
sets of six fields. The rules (today vs. an earlier day, after-finish rounding, lunch break) can only be tested
by running the app. Clearing is done by hand in three places (`clearWorkday`, `normalizeWorkdayClock`, `refreshPastEntries`).
Proposal:
```swift
struct DayEntries: Equatable {           // one loaded list for one day
    var day: String?; var entries: [TodayEntry] = []
    var loaded = false; var error: String?
    mutating func apply(_ entries: [TodayEntry], day: String)
    mutating func reset()
}

struct DifferenceInput {                 // plain values in, answers out
    var workday: Workday; var today: DayEntries; var past: DayEntries
    var tracker: TrackerSnapshot?; var config: AppConfig; var now: Date
    var isLoaded: Bool { get }
    var error: String? { get }
    func gapMinutes(afterFinish: Bool) -> Int
}
```
Benefits: the difference rules move into `Workday.swift`'s world and get checks in `workday-check.swift`
(today vs. past day, not loaded yet, after-finish rounding). The controller keeps only epochs and network calls.
Proof of same behavior: new checks written against the current behavior first, run before and after.
Plan: 1) add `DayEntries` + checks; 2) replace the `today*` fields; 3) replace the `past*` fields;
4) add `DifferenceInput` + checks; 5) move the four controller helpers onto it.

## Morning reminder  [Worth exploring]

Files: Sources/MiteMenu/main.swift (`ReminderKey`, `noteLogon`, `screenIsLocked`, `firstLogon`,
`markReminderHandled`, `reminderApplies`, `offerStartReminder`; ≈80 lines)
Signal: a self-contained feature living in the god object.
Problem: UserDefaults keys and lock-screen detection sit next to menu code. The decision itself is already pure
(`WorkdayMath.shouldRemindToStart`), so the gain is mostly locality.
Proposal: `StartReminder.swift` with a small type that owns the defaults keys and first-logon date, and calls
back `start(from: Date)` / `isBusy` into the controller.
Benefits: −80 lines from main.swift; the feature has one home.
Proof: manual — lock, unlock, wake on a weekday with no clock started; existing `morningReminder` check.
Plan: one commit (move only).

## Config read every second  [Worth exploring]

Files: main.swift `updateStatusItem` (runs at 1 Hz while a clock runs), `currentGapMinutes`, `projectTimerStopNote` — 18 `FavoritesStore.load()` calls.
Signal: slow-ish work on a per-second path.
Problem: each tick reads and decodes the JSON config from disk, sometimes twice. Cheap today, but it also means
a config typo shows a different state in the menu bar than in the open menu.
Proposal: load `AppConfig` once into a property; reload on menu open, after settings save, and on the 30 s poll.
Benefits: one source of truth per tick; less disk I/O.
Proof: `fs_usage` or a counter shows one read per 30 s instead of per second; manual edit of the config file still shows up on menu open.
Plan: one commit, after the first two cards (they remove several of the call sites).

## Considered, not recommended

- **Split into AppCore / App targets.** The swiftc check script already proves the core compiles without AppKit.
  A second SwiftPM target adds `public` noise for one contributor. Revisit if a CLI arrives.
- **`MiteClient` protocol with a recorded transport.** Useful one day, but no test needs it yet; one adapter would
  be a hypothetical seam.
- **Splitting `SettingsWindow.swift` (471 lines).** Under the 600-line signal and not in the hot spots.

## Top recommendation

**Tracking change runner** first: it is mechanical, removes the most duplicated code, and makes the second card
smaller. Then **Day entries and the difference**, which brings the last untested rules under the check script.

## Outcome

Both Strong cards are done, one step per commit. `main.swift` went from 1,242 to 1,099 lines.

1. `MiteClient.finish(_:roundUpTo:)`. The finish-or-pause choice now lives in one place.
2. `performTrackingChange`. Start, resume, pause, finish, and pause working time use it.
3. Resume and finish of the project timer use it too. One change: resuming the timer paused with working time
   reloads today's entries after the resume, not before it.
4. `DayEntries` replaces the four `today*` fields.
5. `DayEntries` replaces the four `past*` fields.
6. `WorkdayDifference` is added, with checks for today and past days, loading, after-finish rounding, and lunch.
7. The menu, Stop dialog, and booking use `WorkdayDifference`. Four controller helpers are gone.

Proof: `Checks/workday-check.swift` printed `ok` before step 1 and after every step, with two new check groups.
A clean `swift build` has no warnings. I didn't do a manual run against mite.

`writeDifference` still has its own async tail, because it may reload an earlier day. The **Morning reminder** and
**Config read every second** cards are still open.
