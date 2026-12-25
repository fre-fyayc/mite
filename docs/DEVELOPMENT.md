# Development

mite menu is one AppKit executable built with Swift Package Manager. There is no Xcode project.

You need macOS 14 or later on Apple silicon and Swift from the Xcode Command Line Tools. Xcode itself is only needed
to recompile the app icon.

## Build and install

```bash
./install.sh
```

Builds a release, writes `~/Applications/Mite Menu.app`, quits a running copy, and opens the new one. Run it again
after every change. The two lines about a missing search path can be ignored.

To run from Terminal without installing:

```bash
swift run
```

Leave the terminal open and quit from the menu. Open at Login only works for the installed app.

## Check

```bash
# The full swiftc line is the first line of the file.
head -1 Checks/workday-check.swift
```

The check covers the working-time rules, the pair list, the menu-bar text, and every call to mite, using recorded
answers instead of the network. It prints `ok`.

To review Settings, render every tab in light and dark mode with sample data:

```bash
swift build && .build/debug/MiteMenu --snapshot-settings /tmp/mite-snapshots
```

The README screenshots are the `-readme` files from that folder, copied to `docs/images/`.

## Release

1. Raise the number in `VERSION`.
2. Add a `## <version>` section at the top of `CHANGELOG.md`.
3. Commit and push `main`.
4. Run `tools/release.sh`.

The script builds the app, zips it, tags `v<version>`, and publishes a GitHub release with the zip. The notes are
the changelog section plus install steps. It needs the `gh` command, logged in.

The app is signed ad hoc, not notarized, so people allow it once in Privacy & Security.

## App icon

The icon is an Icon Composer file in `Icon/AppIcon.icon`. After changing it, `tools/make_icon.sh` compiles it into
`Resources/`, and `tools/icon_review.sh` renders every look into one image.

## The config file

Settings writes `~/.config/mite-menu/config.json`. You can edit it by hand; Settings reloads it when its window comes
to the front. The ids below only show the shape: use **Add Pair** so the app writes the real ids from your account.

```json
{
  "account": "your-account",
  "roundUpMinutes": 15,
  "standardMinutes": 480,
  "differenceProjectId": 1002,
  "differenceServiceId": 12,
  "pairs": [
    { "label": "Customer — Consulting", "projectId": 1001, "serviceId": 10 },
    { "label": "Internal — Meetings", "projectId": 1002, "serviceId": 11 }
  ]
}
```

| Key | Means |
| --- | --- |
| `account` | The subdomain from `your-account.mite.de`. The API key is in the Keychain, never here. |
| `pairs` | The menu's pairs, in order. Each has a `label`, a `projectId`, and a `serviceId`. |
| `roundUpMinutes` | Block size for Finish. `0` or missing stores exact minutes. |
| `roundUpOff` | `true` turns rounding off but keeps the block size. |
| `standardMinutes` | Daily hours in minutes. 480 is 8 hours. Missing means no target. |
| `differenceProjectId`, `differenceServiceId` | The pair that receives the difference. |
| `timesProjectId`, `timesServiceId` | The pair whose entry holds the day's start, breaks, and end. Missing keeps them out of mite. |
| `lunchBreak` | `true` leaves out 30 minutes on days past 6 hours. |
| `startReminder` | `false` turns the morning reminder off. |
| `reminderFromUnlock` | `true` counts the day from unlocking instead of waking. |
| `globalShortcut` | `false` turns ⌃⌥M off. |

## Code

- `ARCHITECTURE.md`: layers, files, and where rules belong.
- `design/DESIGN-SYSTEM.md`: spacing, type, and component tokens.
- `docs/GLOSSARY.md`: one name for each thing on screen.
