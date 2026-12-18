import AppKit

/// One Settings tab: a two-column grid with trailing labels, 520 pt wide, as tall as its content.
/// Changes apply at once. Messages show inline, next to the control they belong to.
class SettingsPane: NSViewController {
    static let width: CGFloat = 520
    static let labelWidth: CGFloat = 150
    static let margin: CGFloat = 20
    /// Width of the control column, for wrapping text.
    static var valueWidth: CGFloat { width - 2 * margin - labelWidth - 8 }

    let grid = NSGridView()
    /// Called after a change is saved to the config file.
    var onConfigChanged: (() -> Void)?

    /// A full-width view above the grid, such as a table. Set it in `build()`.
    var topView: NSView?

    override func loadView() {
        let view = NSView()
        self.view = view
        build()
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.rowSpacing = 8
        grid.columnSpacing = 8
        view.addSubview(grid)
        // Below the required priority, so the tab view can size the pane while the window resizes.
        let width = view.widthAnchor.constraint(equalToConstant: Self.width)
        width.priority = .defaultHigh
        let bottom = grid.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -Self.margin)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            width,
            bottom,
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Self.margin),
        ])
        if let topView {
            topView.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(topView)
            NSLayoutConstraint.activate([
                topView.topAnchor.constraint(equalTo: view.topAnchor, constant: Self.margin),
                topView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Self.margin),
                topView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Self.margin),
                grid.topAnchor.constraint(equalTo: topView.bottomAnchor, constant: 16),
            ])
        } else {
            grid.topAnchor.constraint(equalTo: view.topAnchor, constant: Self.margin).isActive = true
        }
        if grid.numberOfColumns > 0 {
            grid.column(at: 0).xPlacement = .trailing
            grid.column(at: 0).width = Self.labelWidth
        }
        grid.rowAlignment = .firstBaseline
    }

    /// Adds the pane's rows. Called once, from `loadView`.
    func build() {}

    /// Refills the controls from the config file. Called each time Settings opens.
    func reload() {}

    @discardableResult
    func addRow(_ label: String?, _ view: NSView) -> NSGridRow {
        let labelView: NSView = label.map { NSTextField(labelWithString: $0) } ?? NSGridCell.emptyContentView
        return grid.addRow(with: [labelView, view])
    }

    /// Extra space before the next group of rows.
    func addGroupSpacing() {
        guard grid.numberOfRows > 0 else { return }
        grid.row(at: grid.numberOfRows - 1).bottomPadding = 12
    }

    func footnote(_ text: String) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        label.textColor = .secondaryLabelColor
        label.preferredMaxLayoutWidth = Self.valueWidth
        label.isSelectable = false
        return label
    }

    func checkbox(_ title: String, _ action: Selector) -> NSButton {
        let button = NSButton(checkboxWithTitle: title, target: self, action: action)
        return button
    }

    func popup(_ action: Selector?) -> NSPopUpButton {
        let popup = NSPopUpButton()
        popup.autoenablesItems = false
        if let action {
            popup.target = self
            popup.action = action
        }
        return popup
    }

    /// Shows a message in `label` and hides its row when there is none. Errors are red and say what to do.
    func show(_ text: String?, in label: NSTextField, isError: Bool = false) {
        label.stringValue = text ?? ""
        label.textColor = isError ? .systemRed : .secondaryLabelColor
        grid.cell(for: label)?.row?.isHidden = (text ?? "").isEmpty
        fitWindow()
    }

    /// Hides the row of every message label, before the pane is shown.
    func hideRow(of view: NSView) {
        grid.cell(for: view)?.row?.isHidden = true
    }

    /// Makes the window as tall as this pane, keeping its top edge in place.
    func fitWindow() {
        guard let window = view.window, isViewLoaded, view.superview != nil else { return }
        view.layoutSubtreeIfNeeded()
        let content = NSSize(width: Self.width, height: view.fittingSize.height)
        let target = window.frameRect(forContentRect: NSRect(origin: .zero, size: content))
        var frame = window.frame
        guard abs(frame.height - target.height) > 0.5 || abs(frame.width - target.width) > 0.5 else { return }
        frame.origin.y += frame.height - target.height
        frame.size = target.size
        window.setFrame(frame, display: true, animate: window.isVisible)
    }

    /// Saves one change to the config file. Returns false and shows `error` in `label` when it fails.
    @discardableResult
    func saveConfig(reportingIn label: NSTextField, _ change: (inout AppConfig) -> Void) -> Bool {
        do {
            var config = try FavoritesStore.load()
            change(&config)
            try FavoritesStore.save(config)
            onConfigChanged?()
            return true
        } catch {
            show(error.localizedDescription, in: label, isError: true)
            return false
        }
    }
}
