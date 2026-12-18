import AppKit

/// Small parts used on more than one screen. Each is a system control, set up one way.
enum Components {
    /// Secondary text that wraps, such as a footnote or an inline message.
    static func footnote(_ text: String, width: CGFloat = Layout.valueColumn) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = Typography.footnote
        label.textColor = Palette.secondaryText
        label.preferredMaxLayoutWidth = width
        label.isSelectable = false
        return label
    }

    /// A bold title for a popover or an empty state.
    static func headline(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = Typography.headline
        return label
    }

    /// A push button at regular size, for the main action of a group.
    static func button(_ title: String, target: AnyObject?, action: Selector?) -> NSButton {
        let button = NSButton(title: title, target: target, action: action)
        button.bezelStyle = .push
        return button
    }

    /// A small push button next to footnotes, such as "Show Config File in Finder".
    static func smallButton(_ title: String, target: AnyObject?, action: Selector?) -> NSButton {
        let button = button(title, target: target, action: action)
        button.controlSize = .small
        button.font = Typography.footnote
        return button
    }

    /// Shows `text` in red for errors, in secondary text otherwise.
    static func style(_ label: NSTextField, isError: Bool) {
        label.textColor = isError ? Palette.error : Palette.secondaryText
    }

    /// An alert that brings the app forward and stays above other windows, since a menu bar app has no window
    /// of its own to attach it to.
    static func alert(_ title: String, message: String = "", style: NSAlert.Style = .informational) -> NSAlert {
        activateApp()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = style
        alert.window.level = .floating
        return alert
    }
}
