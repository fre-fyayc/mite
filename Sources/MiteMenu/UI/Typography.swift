import AppKit

/// Text styles. System fonts only, at macOS sizes: body 13 pt, footnote 11 pt.
enum Typography {
    /// Footnotes and inline messages under a control.
    static var footnote: NSFont { .systemFont(ofSize: NSFont.smallSystemFontSize) }
    /// A title over a small group: a popover title, an empty state. Bold at body size.
    static var headline: NSFont { .boldSystemFont(ofSize: NSFont.systemFontSize) }
    /// The menu-bar clock. Digits keep their width as they change.
    static var clock: NSFont { .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular) }
}
