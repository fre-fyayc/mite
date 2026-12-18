# Design system

mite menu keeps Apple's look. It is AppKit with system controls only, so the accent is the one the person picked
for their Mac, and light, dark, and Increase Contrast come for free. The tokens in `Sources/MiteMenu/UI/` cover the
few choices the system does not make. Use them in every view; never a raw number, color, or font.

Done check (no hits outside `UI/` and the snapshot code, except `spacing = 0` on stacks with custom spacing):

```bash
grep -rnE 'NSColor\.(system|secondaryLabel|label)|systemFont\(ofSize|boldSystemFont|monospacedDigitSystemFont|spacing = [0-9]|Spacing\([0-9]|Padding = [0-9]|constant: -?[0-9]|equalToConstant: [0-9]|pointSize: [0-9]|setWidth\([0-9]|rowHeight = [0-9]|NSEdgeInsets\(top: [0-9]|preferredMaxLayoutWidth = [0-9]|width: [0-9]{2,}' Sources/MiteMenu --include=*.swift | grep -v "/UI/\|SettingsSnapshot"
```

## Accent

No accent of its own and no color picker. Buttons, checkboxes, and selection follow the Mac's accent. Never set a
tint or a fixed accent color. A brand color, if one comes, belongs on the app icon only.

## Space (`Grid.swift`)

A 4 pt grid. Pick by relation, not by look:

- `Space.related` 8: rows and columns in a grid, controls that belong together, a title and its text.
- `Space.group` 12: between groups inside one pane (`addGroupSpacing()`), below a popover title, before an
  empty state's button.
- `Space.block` 16: between a full-width block (a table) and the grid below it; popover insets.
- `Space.margin` 20: window margins.
- `Space.cellInset` 4: text inside a table cell.

## Layout (`Layout.swift`)

- Settings is `settingsWidth` 520 on every tab, with a `labelColumn` of 150 and trailing labels ending in a colon.
  Popups and wrapping footnotes take `valueColumn`.
- Fields are sized by what they hold: `shortField` for hours, `textField` for an account or key, `popoverControl`
  in popovers, `noteField` in the start prompt. Same kind, same width.
- Windows and tabs size to their content (`SettingsPane.fitWindow()`). Never a fixed window height.
- Tables use `tableRow` rows and show 6 rows; + and − sit under the table as `addRemoveSegment` segments.

## Color (`Palette.swift`)

- `Palette.secondaryText` for footnotes, hints, and secondary table columns.
- `Palette.error` for error messages, always with words that say what to do.
- `Palette.overtime` for the menu-bar time past the daily hours. Color is never the only sign: the menu says
  "overtime".
- Every token is a system color. Never copy a system color's value, and never use a label color as a fill.

## Type (`Typography.swift`)

- Body text is the control's default font. Do not set it.
- `Typography.footnote` (11 pt) for footnotes and inline messages.
- `Typography.headline` (bold 13 pt) for a popover title or an empty-state title.
- `Typography.clock` (monospaced digits) for the menu-bar time, so it does not jitter.

## Components (`Components.swift`)

- `Components.footnote(_:)`: wrapping secondary text. In a Settings pane, call `footnote(_:)` and show messages
  with `show(_:in:isError:)`, which hides the row when there is nothing to say.
- `Components.button` for a group's main action; `Components.smallButton` next to footnotes. One default
  (Return) button per popover or alert, none in Settings tabs.
- `Components.headline` for titles.
- `Components.alert(_:message:style:)` for every alert: it brings the app forward and floats above other windows.
  Titles say what happened or ask the question; buttons name the action in title case.
- Use system controls (`NSButton`, `NSPopUpButton`, `NSTableView`, `NSSegmentedControl`). Never draw a control from
  shapes: it loses the keyboard, focus, and VoiceOver.

## Motion

None of its own. The only animation is the Settings window resizing between tabs, done by AppKit. Add a `Motion`
token file before adding any animation, and respect Reduce Motion.

## Words

Names come from `docs/GLOSSARY.md`. Title case for buttons, menu items, and window titles; sentence case for
labels, footnotes, and messages.
