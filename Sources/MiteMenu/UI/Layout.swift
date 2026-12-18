import AppKit

/// Fixed sizes. A width is chosen for the content it holds, so fields of the same kind line up across tabs.
enum Layout {
    /// The Settings window's content width, the same for every tab.
    static let settingsWidth: CGFloat = 520
    /// The label column in Settings grids. Fits "Add the difference to:".
    static let labelColumn: CGFloat = 150
    /// The control column in Settings grids, for popups and wrapping footnotes.
    static var valueColumn: CGFloat { settingsWidth - 2 * Space.margin - labelColumn - Space.related }
    /// A short value such as daily hours.
    static let shortField: CGFloat = 80
    /// A one-line text field such as the account or API key.
    static let textField: CGFloat = 240
    /// Controls in a popover.
    static let popoverControl: CGFloat = 300
    /// The note field in the start prompt.
    static let noteField: CGFloat = 320
    /// Wrapping text in an empty state.
    static let emptyStateText: CGFloat = 300
    /// Rows in the Settings tables.
    static let tableRow: CGFloat = 22
    /// One + or − segment under a table.
    static let addRemoveSegment: CGFloat = 26
    /// The menu-bar symbol.
    static let statusSymbol: CGFloat = 14
}
