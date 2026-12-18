import AppKit

/// One Settings tab: a two-column grid with trailing labels, `Layout.settingsWidth` wide, as tall as its content.
/// Changes apply at once. Messages show inline, next to the control they belong to.
class SettingsPane: NSViewController {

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
        grid.rowSpacing = Space.related
        grid.columnSpacing = Space.related
        view.addSubview(grid)
        // Below the required priority, so the tab view can size the pane while the window resizes.
        let width = view.widthAnchor.constraint(equalToConstant: Layout.settingsWidth)
        width.priority = .defaultHigh
        let bottom = grid.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -Space.margin)
        bottom.priority = .defaultHigh
        NSLayoutConstraint.activate([
            width,
            bottom,
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Space.margin),
        ])
        if let topView {
            topView.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(topView)
            NSLayoutConstraint.activate([
                topView.topAnchor.constraint(equalTo: view.topAnchor, constant: Space.margin),
                topView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Space.margin),
                topView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Space.margin),
                grid.topAnchor.constraint(equalTo: topView.bottomAnchor, constant: Space.block),
            ])
        } else {
            grid.topAnchor.constraint(equalTo: view.topAnchor, constant: Space.margin).isActive = true
        }
        if grid.numberOfColumns > 0 {
            grid.column(at: 0).xPlacement = .trailing
            grid.column(at: 0).width = Layout.labelColumn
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
        grid.row(at: grid.numberOfRows - 1).bottomPadding = Space.group
    }

    func footnote(_ text: String) -> NSTextField {
        Components.footnote(text)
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
        Components.style(label, isError: isError)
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
        let content = NSSize(width: Layout.settingsWidth, height: view.fittingSize.height)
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
