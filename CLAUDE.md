# mite menu

AppKit menu-bar app for mite time tracking. One SwiftPM target, no Xcode project.

- Design rules: `design/DESIGN-SYSTEM.md`. Use its tokens; never raw colors, fonts, spacing, or sizes.
- Architecture and layers: `ARCHITECTURE.md`. Rules go in plain values with a check, not in `AppController`.
- Names: `docs/GLOSSARY.md`. One name per thing on screen.
- Check the rules: the `swiftc` line at the top of `Checks/workday-check.swift`.
- Review Settings: `swift build && .build/debug/MiteMenu --snapshot-settings <folder>` writes light and dark PNGs.
- Install and restart the app: `./install.sh`.
