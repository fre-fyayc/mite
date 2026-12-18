# Stories

## P1. Manage pairs in Settings

As someone who tracks time on a handful of projects, I want to rename, reorder, and remove pairs in Settings, so I
never have to edit a JSON file to keep the menu tidy.

Source: design review 2026-12-18, H4.

Status: built on 2026-12-18. The layout is checked in light and dark snapshots, and PairList has checks. Not yet
tried by hand: rename, drag, keyboard moves, Undo, and VoiceOver.

Acceptance:
- [ ] The Pairs tab lists every pair in menu order, with its name and its project and service.
- [ ] Double-clicking a name, or pressing Return on a selected row, renames it in place. Return saves, Escape
      cancels, and an empty name keeps the old one.
- [ ] Dragging a row, or choosing Move Up or Move Down (⌥⌘↑, ⌥⌘↓), changes its place in the menu.
- [ ] The − button, Delete, or Remove in the context menu takes the selected pairs out of the menu.
- [ ] Edit > Undo names each change ("Undo Remove Pair") and restores it, including the pair's place.
- [ ] + opens a popover with Project, Service, and Name. Name is filled with the suggested name and can be changed.
      Add Pair is disabled for a project and service that is already a pair.
- [ ] Every change saves to the config file at once, and the menu shows it the next time it opens.
- [ ] Removing the pair that receives the difference says so in the tab and points to Working Time.
- [ ] Pairs whose project or service is no longer active in mite say so in the list.
- [ ] If the config file changes on disk while Settings is open, the list reloads when the window becomes key again.

UX:
- Flow: Settings… (⌘,) or "Add a Pair…" in the menu → Pairs tab → select a row → rename (Return), move (drag,
  ⌥⌘↑/↓), or remove (⌫) → the change shows at once and saves → ⌘Z undoes it. Adding: + → popover → choose Project,
  then Service → Name is filled in → Return adds, the new row is selected, the popover closes; Escape closes it
  without adding.
- Surface: a table inline in the Pairs tab for rename, move, and remove. That row of the table: changes one value
  on something already on screen. A popover on + for adding. That row: a few related choices tied to one control.
  No sheet and no confirmation dialog, because every change can be undone.
- Layout: the table first, 6 rows tall, with columns **Name** (editable) and **Project and Service** (secondary
  text). Under it, the +/− buttons on the leading edge. Then **Finish:** Round the whole entry up to 15 minutes. Then
  the footnote with **Show Config File in Finder**. The Project and Service pickers move from the tab into the
  popover.
- States:
  - Empty, connected: in the table, "No Pairs" with "Pairs you add appear in the menu, ready to start a timer." and
    an **Add Pair…** button that opens the popover.
  - Empty, not connected: "Connect to mite to add pairs." with a **Connect…** button that opens the Connection tab.
    + is disabled with the tooltip "Connect to mite first".
  - Loading: the popover's pickers say "Loading projects…" until the catalog arrives. The table never waits.
  - Error: inline under the table, "Unable to save the pairs. <reason>". The list goes back to what the file holds.
  - Already a pair: in the popover, "Customer — Consulting is already in the menu." Add Pair is disabled.
  - Same name as another pair: accepted, with the note "Another pair is also named Customer — Consulting." under
    the table.
  - Not active in mite: the second column reads "Not active in mite", with the tooltip "This project or service is
    archived or was removed in mite. The menu shows the pair as unavailable."
  - Difference pair removed: "Customer — Administration received the difference. Choose another pair in Working
    Time." with a **Working Time** button that opens that tab. Undo restores both.
  - Too much: long names truncate in the middle, with the full name as the tooltip. The project picker supports
    type-to-select. Many pairs scroll inside the 6-row table.
  - Done: the changed row stays selected. A new pair is selected and scrolled into view.
- Words:
  - Column headers "Name", "Project and Service". Buttons + and − (icon-only).
  - Context menu: "Rename", "Move Up", "Move Down", "Remove".
  - Popover: title "Add Pair". Labels "Project:", "Service:", "Name:". Button "Add Pair" (default).
  - Undo: "Add Pair", "Rename Pair", "Move Pair", "Remove Pair". Several rows: "Remove Pairs".
  - Footnote: "Removing a pair leaves its entries in mite."
- Hover: + "Add a project and service to the menu". − "Remove the selected pair from the menu (⌫)". Truncated names
  show in full.
- Access: Tab reaches the table, then +, then −. Arrows move the selection. Return renames. ⌫ and ⌘⌫ remove.
  ⌥⌘↑/↓ move. ⌘Z undoes. VoiceOver reads the table as "Pairs" and each row as "<name>, <project and service>", and
  offers Rename, Move Up, Move Down, and Remove as row actions. The + and − buttons read "Add Pair" and "Remove
  Pair". "Not active in mite" is a word, not a color.
- Check after building: snapshots of Pairs empty (connected and not connected), with 3 pairs (one not active), and
  the popover open, in light and dark. Then a keyboard-only run, a VoiceOver run, and an Accessibility Inspector
  audit.
