import AppKit

/// Settings tab for the pairs in the menu: rename, reorder, remove, and add them, each with Undo.
/// Also holds how Finish rounds project time. Every change is saved to the config file at once.
final class PairsPane: SettingsPane, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate, NSMenuDelegate {
    /// Opens another Settings tab, for the Connect and Working Time buttons.
    var onShowTab: ((SettingsTab) -> Void)?

    private static let rowType = NSPasteboard.PasteboardType("com.mite-menu.pair-row")
    private static let visibleRows = 6

    private let table = PairsTableView()
    private let scroll = NSScrollView()
    private let addRemove = NSSegmentedControl()
    private let emptyState = NSStackView()
    private let emptyTitle = NSTextField(labelWithString: "")
    private let emptyText = NSTextField(wrappingLabelWithString: "")
    private let emptyButton = NSButton(title: "", target: nil, action: nil)
    private lazy var message = footnote("")
    private let messageButton = NSButton(title: "", target: nil, action: nil)
    private var messageTab: SettingsTab?
    private var messageRow: NSStackView?
    private lazy var roundUpBox = checkbox("Round the whole entry up to 15 minutes", #selector(toggleRoundUp))
    private lazy var roundMessage = footnote("")
    private var popover: NSPopover?

    private var pairs: [FavoritePair] = []
    private var projects: [MiteProject] = []
    private var services: [MiteService] = []
    private var connected = false
    private var draggedRows = IndexSet()

    override func build() {
        title = "Pairs"
        buildTable()
        let tableBox = NSView()
        tableBox.translatesAutoresizingMaskIntoConstraints = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        emptyState.translatesAutoresizingMaskIntoConstraints = false
        tableBox.addSubview(scroll)
        tableBox.addSubview(emptyState)
        let tableWidth = SettingsPane.width - 2 * SettingsPane.margin
        let tableHeight = (table.headerView?.frame.height ?? 24) + CGFloat(Self.visibleRows) * (table.rowHeight + table.intercellSpacing.height) + 4
        NSLayoutConstraint.activate([
            tableBox.widthAnchor.constraint(equalToConstant: tableWidth),
            tableBox.heightAnchor.constraint(equalToConstant: tableHeight),
            scroll.topAnchor.constraint(equalTo: tableBox.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: tableBox.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: tableBox.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: tableBox.trailingAnchor),
            emptyState.centerXAnchor.constraint(equalTo: tableBox.centerXAnchor),
            emptyState.centerYAnchor.constraint(equalTo: tableBox.centerYAnchor, constant: 10),
            emptyState.widthAnchor.constraint(lessThanOrEqualToConstant: 320),
        ])
        buildEmptyState()
        buildAddRemove()

        messageButton.bezelStyle = .push
        messageButton.controlSize = .small
        messageButton.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        messageButton.target = self
        messageButton.action = #selector(openMessageTab)
        message.preferredMaxLayoutWidth = tableWidth
        let messageRow = NSStackView(views: [message, messageButton])
        messageRow.orientation = .vertical
        messageRow.alignment = .leading
        messageRow.spacing = 6

        let top = NSStackView(views: [tableBox, addRemove, messageRow])
        top.orientation = .vertical
        top.alignment = .leading
        top.spacing = 0
        top.setCustomSpacing(8, after: addRemove)
        messageRow.isHidden = true
        self.messageRow = messageRow
        topView = top
        addRow("Finish:", roundUpBox)
        addRow(nil, footnote("Pause always keeps the exact minutes."))
        addRow(nil, roundMessage)
        hideRow(of: roundMessage)
        addGroupSpacing()
        addRow(nil, footnote("Removing a pair leaves its entries in mite. Pairs are saved in \(FavoritesStore.displayPath)."))
        let reveal = NSButton(title: "Show Config File in Finder", target: self, action: #selector(revealConfig))
        reveal.bezelStyle = .push
        reveal.controlSize = .small
        reveal.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        addRow(nil, reveal)
    }

    private func buildTable() {
        let name = NSTableColumn(identifier: .init("name"))
        name.title = "Name"
        name.width = 220
        name.minWidth = 120
        let detail = NSTableColumn(identifier: .init("detail"))
        detail.title = "Project and Service"
        detail.minWidth = 120
        table.addTableColumn(name)
        table.addTableColumn(detail)
        table.style = .fullWidth
        table.rowHeight = 22
        table.usesAlternatingRowBackgroundColors = true
        table.allowsMultipleSelection = true
        table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.doubleAction = #selector(renameClicked)
        table.registerForDraggedTypes([Self.rowType])
        table.setDraggingSourceOperationMask(.move, forLocal: true)
        table.setAccessibilityLabel("Pairs")
        let menu = NSMenu()
        menu.delegate = self
        table.menu = menu
        table.onRename = { [weak self] in self?.beginRename(row: self?.table.selectedRow ?? -1) }
        table.onRemove = { [weak self] in self?.remove(rows: self?.table.selectedRowIndexes ?? []) }
        table.onMove = { [weak self] offset in self?.move(rows: self?.table.selectedRowIndexes ?? [], by: offset) }
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .bezelBorder
    }

    private func buildEmptyState() {
        emptyTitle.font = NSFont.boldSystemFont(ofSize: NSFont.systemFontSize)
        emptyText.alignment = .center
        emptyText.textColor = .secondaryLabelColor
        emptyText.preferredMaxLayoutWidth = 300
        emptyButton.bezelStyle = .push
        emptyButton.target = self
        emptyButton.action = #selector(emptyAction(_:))
        for view in [emptyTitle, emptyText, emptyButton] {
            emptyState.addArrangedSubview(view)
        }
        emptyState.orientation = .vertical
        emptyState.alignment = .centerX
        emptyState.spacing = 6
        emptyState.setCustomSpacing(12, after: emptyText)
    }

    private func buildAddRemove() {
        addRemove.segmentStyle = .smallSquare
        addRemove.trackingMode = .momentary
        addRemove.segmentCount = 2
        addRemove.setImage(NSImage(systemSymbolName: "plus", accessibilityDescription: "Add Pair"), forSegment: 0)
        addRemove.setImage(NSImage(systemSymbolName: "minus", accessibilityDescription: "Remove Pair"), forSegment: 1)
        addRemove.setWidth(26, forSegment: 0)
        addRemove.setWidth(26, forSegment: 1)
        addRemove.setToolTip("Remove the selected pair from the menu (⌫)", forSegment: 1)
        addRemove.target = self
        addRemove.action = #selector(addRemoveClicked(_:))
    }

    // MARK: Loading

    override func reload() {
        let config = try? FavoritesStore.load()
        pairs = config?.pairs ?? []
        connected = !(config?.account ?? "").isEmpty && Keychain.load() != nil
        let minutes = config?.roundUpMinutes.flatMap { $0 > 0 ? $0 : nil } ?? 15
        roundUpBox.title = "Round the whole entry up to \(minutes) minutes"
        roundUpBox.state = config?.activeRoundUpMinutes != nil ? .on : .off
        view.window?.undoManager?.removeAllActions(withTarget: self)
        table.reloadData()
        showMessage(nil)
        hideRow(of: roundMessage)
        updateControls()
    }

    /// Picks up edits made to the config file while Settings was open. Undo cannot reach past them.
    func reloadIfChanged() {
        guard let filePairs = (try? FavoritesStore.load())?.pairs, filePairs != pairs else { return }
        pairs = filePairs
        view.window?.undoManager?.removeAllActions(withTarget: self)
        table.reloadData()
        updateControls()
    }

    func updateCatalog(projects: [MiteProject], services: [MiteService]) {
        self.projects = projects.sorted {
            Self.title(of: $0).localizedCaseInsensitiveCompare(Self.title(of: $1)) == .orderedAscending
        }
        self.services = services.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        connected = connected || !projects.isEmpty
        guard isViewLoaded else { return }
        table.reloadData()
        updateControls()
    }

    private var catalogLoaded: Bool { !projects.isEmpty || !services.isEmpty }

    private func updateControls() {
        let empty = pairs.isEmpty
        emptyState.isHidden = !empty
        // Stripes behind the empty-state text make it harder to read.
        table.usesAlternatingRowBackgroundColors = !empty
        if connected {
            emptyTitle.stringValue = "No Pairs"
            emptyTitle.isHidden = false
            emptyText.stringValue = "Pairs you add appear in the menu, ready to start a timer."
            emptyButton.title = "Add Pair…"
        } else {
            emptyTitle.isHidden = true
            emptyText.stringValue = "Connect to mite to add pairs."
            emptyButton.title = "Connect…"
        }
        addRemove.setEnabled(connected, forSegment: 0)
        addRemove.setToolTip(connected ? "Add a project and service to the menu" : "Connect to mite first", forSegment: 0)
        addRemove.setEnabled(!table.selectedRowIndexes.isEmpty, forSegment: 1)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int {
        pairs.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let column = tableColumn, pairs.indices.contains(row) else { return nil }
        let pair = pairs[row]
        let isName = column.identifier.rawValue == "name"
        let cell = tableView.makeView(withIdentifier: column.identifier, owner: self) as? NSTableCellView ?? makeCell(column.identifier, editable: isName)
        guard let field = cell.textField else { return cell }
        if isName {
            field.stringValue = pair.label
            field.toolTip = pair.label
        } else {
            let detail = detailText(for: pair)
            field.stringValue = detail.text
            field.textColor = .secondaryLabelColor
            field.toolTip = detail.tooltip
        }
        return cell
    }

    private func makeCell(_ identifier: NSUserInterfaceItemIdentifier, editable: Bool) -> NSTableCellView {
        let cell = NSTableCellView()
        cell.identifier = identifier
        let field = NSTextField(labelWithString: "")
        field.lineBreakMode = .byTruncatingMiddle
        field.translatesAutoresizingMaskIntoConstraints = false
        if editable {
            field.isEditable = true
            field.delegate = self
        }
        cell.addSubview(field)
        cell.textField = field
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
            field.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4),
            field.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    private func detailText(for pair: FavoritePair) -> (text: String, tooltip: String?) {
        guard catalogLoaded else { return ("", nil) }
        guard let project = projects.first(where: { $0.id == pair.projectId }),
              let service = services.first(where: { $0.id == pair.serviceId })
        else {
            return ("Not active in mite", "This project or service is archived or was removed in mite. The menu shows the pair as unavailable.")
        }
        let text = "\(Self.title(of: project)) · \(service.name)"
        return (text, text)
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        updateControls()
    }

    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
        let item = NSPasteboardItem()
        item.setString(String(row), forType: Self.rowType)
        return item
    }

    func tableView(_ tableView: NSTableView, draggingSession session: NSDraggingSession, willBeginAt screenPoint: NSPoint, forRowIndexes rowIndexes: IndexSet) {
        draggedRows = rowIndexes
    }

    func tableView(_ tableView: NSTableView, validateDrop info: NSDraggingInfo, proposedRow row: Int, proposedDropOperation dropOperation: NSTableView.DropOperation) -> NSDragOperation {
        guard info.draggingSource as? NSTableView === table else { return [] }
        if dropOperation == .on {
            tableView.setDropRow(row, dropOperation: .above)
        }
        return .move
    }

    func tableView(_ tableView: NSTableView, acceptDrop info: NSDraggingInfo, row: Int, dropOperation: NSTableView.DropOperation) -> Bool {
        let result = PairList.moving(pairs, rows: draggedRows, to: row)
        guard result.pairs != pairs else { return false }
        commit(result.pairs, action: "Move Pair", select: result.rows)
        return true
    }

    // MARK: Rename

    @objc private func renameClicked() {
        beginRename(row: table.clickedRow)
    }

    private func beginRename(row: Int) {
        guard pairs.indices.contains(row) else { return }
        table.selectRowIndexes([row], byExtendingSelection: false)
        table.editColumn(0, row: row, with: nil, select: true)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        // Escape cancels the rename and puts the old name back.
        guard commandSelector == #selector(NSResponder.cancelOperation(_:)) else { return false }
        let row = table.row(for: control)
        control.abortEditing()
        if row >= 0 {
            table.reloadData(forRowIndexes: [row], columnIndexes: [0])
        }
        view.window?.makeFirstResponder(table)
        return true
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? NSTextField else { return }
        let row = table.row(for: field)
        guard pairs.indices.contains(row) else { return }
        let renamed = PairList.renaming(pairs, row: row, to: field.stringValue)
        guard renamed != pairs else {
            field.stringValue = pairs[row].label
            return
        }
        commit(renamed, action: "Rename Pair", select: [row])
        if PairList.nameIsShared(pairs, row: row) {
            showMessage("Another pair is also named \(pairs[row].label).")
        }
    }

    // MARK: Add, move, remove

    @objc private func addRemoveClicked(_ sender: NSSegmentedControl) {
        if sender.selectedSegment == 0 {
            showAddPopover(from: sender, rect: sender.bounds)
        } else {
            remove(rows: table.selectedRowIndexes)
        }
    }

    @objc private func emptyAction(_ sender: NSButton) {
        if connected {
            showAddPopover(from: sender, rect: sender.bounds)
        } else {
            onShowTab?(.connection)
        }
    }

    private func showAddPopover(from view: NSView, rect: NSRect) {
        guard connected else { return }
        popover?.close()
        let controller = AddPairController(projects: projects, services: services, existing: pairs)
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = controller
        controller.onAdd = { [weak self, weak popover] pair in
            popover?.close()
            self?.add(pair)
        }
        popover.show(relativeTo: rect, of: view, preferredEdge: .maxY)
        self.popover = popover
    }

    private func add(_ pair: FavoritePair) {
        commit(pairs + [pair], action: "Add Pair", select: [pairs.count])
        if PairList.nameIsShared(pairs, row: pairs.count - 1) {
            showMessage("Another pair is also named \(pair.label).")
        }
        view.window?.makeFirstResponder(table)
    }

    private func remove(rows: IndexSet) {
        let rows = rows.filteredIndexSet { pairs.indices.contains($0) }
        guard !rows.isEmpty else { return }
        let next = min(rows.first ?? 0, pairs.count - rows.count - 1)
        commit(PairList.removing(pairs, rows: rows), action: rows.count == 1 ? "Remove Pair" : "Remove Pairs", select: next >= 0 ? [next] : [])
    }

    private func move(rows: IndexSet, by offset: Int) {
        guard let first = rows.first, let last = rows.last else { return }
        let destination = offset < 0 ? first - 1 : last + 2
        guard destination >= 0, destination <= pairs.count else { return }
        let result = PairList.moving(pairs, rows: rows, to: destination)
        guard result.pairs != pairs else { return }
        commit(result.pairs, action: "Move Pair", select: result.rows)
    }

    /// Saves the new list, selects `rows`, and registers the way back with Undo.
    private func commit(_ newPairs: [FavoritePair], action: String, select rows: IndexSet) {
        let oldPairs = pairs
        let oldSelection = table.selectedRowIndexes
        let difference: (project: Int?, service: Int?)
        do {
            var config = try FavoritesStore.load()
            difference = (config.differenceProjectId, config.differenceServiceId)
            config.pairs = newPairs
            try FavoritesStore.save(config)
        } catch {
            showMessage("Unable to save the pairs. \(error.localizedDescription)", isError: true)
            reloadIfChanged()
            return
        }
        pairs = newPairs
        table.reloadData()
        table.selectRowIndexes(rows, byExtendingSelection: false)
        if let row = rows.last {
            table.scrollRowToVisible(row)
        }
        if let undo = view.window?.undoManager {
            undo.registerUndo(withTarget: self) { pane in
                pane.commit(oldPairs, action: action, select: oldSelection)
            }
            undo.setActionName(action)
        }
        onConfigChanged?()
        updateControls()
        showMessage(nil)
        // The difference ids stay in the config, so Undo brings the pair back with its role.
        if let project = difference.project, let service = difference.service,
           let lost = oldPairs.first(where: { $0.projectId == project && $0.serviceId == service }),
           !newPairs.contains(where: { $0.projectId == project && $0.serviceId == service }) {
            showMessage("\(lost.label) received the difference. Choose another pair in Working Time.", tab: .workingTime)
        }
    }

    // MARK: Context menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let rows = contextRows()
        guard !rows.isEmpty else { return }
        if rows.count == 1 {
            menu.addItem(withTitle: "Rename", action: #selector(contextRename), keyEquivalent: "").target = self
        }
        if let first = rows.first, first > 0 {
            menu.addItem(withTitle: "Move Up", action: #selector(contextMoveUp), keyEquivalent: "").target = self
        }
        if let last = rows.last, last < pairs.count - 1 {
            menu.addItem(withTitle: "Move Down", action: #selector(contextMoveDown), keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Remove", action: #selector(contextRemove), keyEquivalent: "").target = self
    }

    /// The clicked row, or the whole selection when the click was inside it.
    private func contextRows() -> IndexSet {
        let clicked = table.clickedRow
        guard clicked >= 0 else { return table.selectedRowIndexes }
        return table.selectedRowIndexes.contains(clicked) ? table.selectedRowIndexes : [clicked]
    }

    @objc private func contextRename() {
        beginRename(row: contextRows().first ?? -1)
    }

    @objc private func contextMoveUp() {
        move(rows: contextRows(), by: -1)
    }

    @objc private func contextMoveDown() {
        move(rows: contextRows(), by: 1)
    }

    @objc private func contextRemove() {
        remove(rows: contextRows())
    }

    // MARK: Messages and other actions

    private func showMessage(_ text: String?, isError: Bool = false, tab: SettingsTab? = nil) {
        messageTab = tab
        messageButton.title = tab?.title ?? ""
        messageButton.isHidden = tab == nil
        message.stringValue = text ?? ""
        message.textColor = isError ? .systemRed : .secondaryLabelColor
        messageRow?.isHidden = text == nil
        fitWindow()
    }

    @objc private func openMessageTab() {
        if let messageTab {
            onShowTab?(messageTab)
        }
    }

    @objc private func toggleRoundUp() {
        let on = roundUpBox.state == .on
        let saved = saveConfig(reportingIn: roundMessage) { config in
            config.roundUpOff = !on
            if on, (config.roundUpMinutes ?? 0) <= 0 {
                config.roundUpMinutes = 15
            }
        }
        if !saved {
            roundUpBox.state = on ? .off : .on
        }
    }

    @objc private func revealConfig() {
        do {
            try FavoritesStore.ensureFile()
            NSWorkspace.shared.activateFileViewerSelecting([FavoritesStore.fileURL])
        } catch {
            showMessage("Unable to show the config file. \(error.localizedDescription)", isError: true)
        }
    }

    static func title(of project: MiteProject) -> String {
        let customer = project.customerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return customer.isEmpty ? project.name : "\(customer) — \(project.name)"
    }

    /// For the snapshot mode: opens the add popover.
    func showAddPopoverForSnapshot() {
        showAddPopover(from: addRemove, rect: addRemove.bounds)
    }

    var popoverViewForSnapshot: NSView? {
        popover?.contentViewController?.view.window?.contentView?.superview
    }
}

/// The pairs table, with the keys the Pairs tab needs: Return renames, Delete removes, Option-Command-arrows move.
final class PairsTableView: NSTableView {
    var onRename: (() -> Void)?
    var onRemove: (() -> Void)?
    var onMove: ((Int) -> Void)?

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .option, .shift, .control])
        let returnKey = event.keyCode == 36 || event.keyCode == 76
        let deleteKey = event.keyCode == 51 || event.keyCode == 117
        if returnKey, flags.isEmpty {
            onRename?()
        } else if deleteKey, flags.isEmpty || flags == .command {
            onRemove?()
        } else if event.keyCode == 126, flags == [.command, .option] {
            onMove?(-1)
        } else if event.keyCode == 125, flags == [.command, .option] {
            onMove?(1)
        } else {
            super.keyDown(with: event)
        }
    }
}
