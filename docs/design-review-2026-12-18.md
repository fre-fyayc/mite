# Design review, 2026-12-18

Scope: the status item and its menu, the alerts (Stop working time, morning reminder, errors), the note prompt, and
the Settings window. Checked against bama's `mac-design` rules (numbers below refer to `design-rules.md`).
The review is from the code. There are no snapshots yet, because the app has no snapshot mode and its menu only
shows on a click.

**Archetype:** a menu bar extra, plus panels (the note prompt and alerts), plus a Settings window. The status menu
is the app's menu bar. The toolbar and sidebar rules apply to Settings only.

## High

### H1. Copy and paste do not work in text fields
Files: main.swift (no `NSApp.mainMenu` is set anywhere)
Rule: 79, menus.md ("its main menu needs App, Edit, Window, and Help").
In AppKit, Command-V, C, X, A, and Z reach a text field only through the main menu's Edit items. Without a main
menu, pasting a ticket id into the note prompt, or the API key into Settings, does nothing (right-click Paste still
works). This is the most common action in the app.
Fix: build a small main menu at launch: App (Settings… ⌘,, Quit ⌘Q), Edit (Undo, Redo, Cut, Copy, Paste, Select All),
and Window. The app stays a menu bar app, so this menu only shows while Settings is open, but its shortcuts work in
every alert.

### H2. The bottom of the status menu mixes settings with actions
Files: main.swift `addFooter`
Rules: 37, 54, 55 (purpose), 57.
The footer has eight items. "Add pair…" (or "Connect…") and "Daily hours…" both open the same window. "Open config"
reveals a file in Finder. Three checkmark items are settings ("Round up to 15 minutes", "Deduct 30 min lunch break",
"Remind me to start working time"). Then Quit. These sit next to the actions people use every hour.
Fix: one **Settings…** item (⌘,) and **Quit mite menu** (⌘Q). Move the three switches into Settings. Optionally keep
round-up in the menu, since it changes what Finish does; put it next to Finish rather than in the footer.

### H3. The Settings window is one tall custom form with Save buttons
Files: SettingsWindow.swift
Rules: 19, 32, 51, 52, 54, 64, 70.
- One 520 × 780 pt window with four stacked sections. It is taller than its content, which leaves an empty band
  (rule 52).
- "Save connection" and "Save working time" buttons: Settings should apply at once (rule 54). The connection is the
  exception, because it is checked against mite. Name that button **Connect**.
- It opens with the cursor in the account field, even when the account is already set (rule 51).
- Feedback appears in one status line at the bottom of the window, far from the control that caused it (rule 64).
- Labels sit above the controls ("Daily hours", "Add the difference to"), and their widths are hard-coded, so
  values do not line up.
- The window title is "mite menu" (rule 19). Use "mite menu Settings" with one pane, or the tab name with tabs.
Fix: tabs **Connection**, **Pairs**, **Working time**, each an `NSGridView` with trailing labels and controls
that apply on change. Errors go inline under the field they belong to. The window sizes to each tab. No initial
focus.

### H4. Pairs can only be renamed, reordered, or removed in a JSON file
Files: SettingsWindow.swift hint text, main.swift "Open config"
Rules: 55 (agency), 43.
Settings can add a pair, but every other change means editing `~/.config/mite-menu/config.json`.
Fix: a **Pairs** tab with a table (name editable in place, drag to reorder, the − button removes it, with Undo).
"Open config" can then go. This is a feature, not a restyle; run `ux-design` on it first.

## Medium

### M1. The most important line in the menu is the dimmest
Files: main.swift `addWorkday`, `workdayHeader`, `rebuildMenu`, `addToday`
Rule: 56.
Working time, the running timer's headline and note, and "Today" are all disabled items, which macOS draws in gray.
The working-time line can grow long: "Working time · yesterday · 7:12:03 of 8:00 · 30 min lunch deducted · stopped
at 10:45 · overtime".
Fix: on macOS 14 and later, `NSMenuItem.sectionHeader(title:)` for "Today" and "Working time". On 14.4 and later,
put the clock on one line and the state ("paused", "30 min lunch deducted") in `NSMenuItem.subtitle`. Both mean
raising the deployment target from macOS 13. Otherwise, use a small custom view item for the status line.

### M2. Alert titles do not say what is happening
Files: main.swift `confirmStopWorkday`, `presentError`
- Stop: the title is "This stops the day for today". Make it a question, **Stop working time for today?**, and mark
  the first button `hasDestructiveAction`, since the day cannot be resumed.
- Errors: every error is titled "mite menu". The title should name what failed ("Couldn't start the timer",
  "Couldn't save the difference"), with mite's message as the body.

### M3. Overtime is shown by color alone in the menu bar
Files: main.swift `updateStatusItem`
Rule: 28.
After the daily target, the menu-bar time turns red. The word "overtime" only appears in the tooltip and the menu.
Fix: also swap the symbol (for example `timer` → `exclamationmark.circle`), or add "+0:12" after the clock.

### M4. The menu-bar clock jumps in width and ticks seconds
Files: NotePrompt.swift `formatDuration`, main.swift `updateStatusItem`
Rules: 58 (feeling), 55.
The time goes from `59:59` to `1:00:00`, so the items next to it shift. With both clocks running, the text reads
`2:14:07 · 0:42:13`, which changes every second.
Fix: show `h:mm` in the menu bar (seconds stay in the menu), and always use `h:mm` so the width stays the same.
A calmer item that still updates each minute.

### M5. The time disappears while a change is sent
Files: main.swift `updateStatusItem` (`isBusy` → " …")
Rule: 25.
Pause, Finish, and Start replace the time with "…" until mite answers.
Fix: keep the time and dim it, or show the new state at once (optimistic) and roll back on error.

## Low

- **L1. Menu items use sentence case.** macOS menus use title case: "Add Pair…", "Daily Hours…", "Show Config File
  in Finder" (it reveals the file, it does not open it), "Quit mite menu".
- **L2. No shortcut for the main daily actions.** A global shortcut to open the menu, or to pause and resume
  working time, fits an app used dozens of times a day (rule 7). Inside the open menu, letter keys could be
  assigned to Pause (P), Finish (F), and the first pairs (1–9). That needs `os-integrations` for the global part.
- **L3. Locked entries end in "(locked)".** A `lock` symbol image on the item reads faster. All or none within
  Today (rule 20).

## Already good

- The note prompt focuses its field, Return starts, Escape cancels, and the title names the pair (rule 51
  allows focus here: it is a typing panel).
- The morning reminder asks a question and its buttons name what happens ("Start from 8:10", "Later",
  "Not today").
- Unavailable actions stay visible and disabled ("(unavailable)") instead of disappearing (rule 17).
- The status item uses an SF Symbol template image and monospaced digits.

## Suggested order

1. H1 (copy and paste): small, and it fixes something that is broken today.
2. H2 + L1 (menu footer and title case): small, and it makes the menu calmer at once.
3. M2 (alert titles and destructive button): small.
4. H3 (Settings tabs), then H4 (Pairs tab) after a `ux-design` pass.
5. M1, M3, M4, M5 as one "status item" pass. M1 depends on deciding the macOS 14 or 14.4 deployment target.

## Outcome

Done on 2026-12-18, one commit each:

- **H1:** `MainMenu.swift` adds App (Settings… ⌘,, Quit ⌘Q), Edit, and Window menus.
- **M2:** each error alert's title says what failed. The Stop alert asks "Stop working time for today?" and marks
  Stop as destructive.
- **H3:** Settings has three tabs: Connection, Pairs, and Working Time (`SettingsPane` and one file per tab).
  Changes apply at once and messages show inline. Each tab sizes to its content, and Settings opens with no field
  focused. `MiteMenu --snapshot-settings <folder>` renders each tab in light and dark mode.
- **H2 + L1:** the menu footer is down to Settings… and Quit mite menu, plus Connect… while not connected. The
  switches moved to Settings. "Choose a Pair for the Difference…", "Add a Pair…", and "Connect…" open the right tab.
  Menu items and alert buttons use title case. While the config file cannot be read, the menu offers "Show Config
  File in Finder".

H4 is built as story P1 in `docs/STORIES.md`. Also done: M1 (section headers and subtitles, macOS 14 minimum),
M3 and M4 (`h:mm` in the menu bar, `+0:12` past the daily hours), M5 (the time dims while saving), L2 (⌃⌥M and
1 to 9 in the menu), and L3 (a lock on locked entries). Nothing from this review is open.
