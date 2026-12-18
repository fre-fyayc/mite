import AppKit

/// Spacing on a 4 pt grid. Use these instead of numbers in stack spacing, grid spacing, padding, and insets.
enum Space {
    /// Text inside a table cell, from the cell edge.
    static let cellInset: CGFloat = 4
    /// Between related controls: grid rows and columns, a title and its text.
    static let related: CGFloat = 8
    /// Between groups of rows inside one pane, and below a popover title.
    static let group: CGFloat = 12
    /// Between a full-width block (a table) and the grid under it; popover insets.
    static let block: CGFloat = 16
    /// Window margins.
    static let margin: CGFloat = 20
}
