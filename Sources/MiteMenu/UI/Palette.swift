import AppKit

/// Colors by role. Each one is a system color, so it follows light, dark, Increase Contrast, and the Mac's accent.
/// Never use a fixed color or copy a system color's value.
enum Palette {
    /// Footnotes, hints, and the second column of a table.
    static let secondaryText = NSColor.secondaryLabelColor
    /// Error messages. Always with words that say what to do.
    static let error = NSColor.systemRed
    /// Working time past the daily hours, in the menu bar. Never the only sign: the menu also says "overtime".
    static let overtime = NSColor.systemRed
}
