import AppKit

/// The popover on the Pairs tab's + button: choose a project and a service, check the suggested name, add.
final class AddPairController: NSViewController, NSTextFieldDelegate {
    var onAdd: ((FavoritePair) -> Void)?

    private let projects: [MiteProject]
    private let services: [MiteService]
    private let existing: [FavoritePair]
    private let projectPopup = NSPopUpButton()
    private let servicePopup = NSPopUpButton()
    private let nameField = NSTextField()
    private let message = NSTextField(wrappingLabelWithString: "")
    private let addButton = NSButton(title: "Add Pair", target: nil, action: nil)
    /// Once the name is typed by hand, choosing another project or service no longer replaces it.
    private var nameEdited = false

    /// `projects` and `services` are sorted for display. Empty lists show a loading state.
    init(projects: [MiteProject], services: [MiteService], existing: [FavoritePair]) {
        self.projects = projects
        self.services = services
        self.existing = existing
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func loadView() {
        let title = NSTextField(labelWithString: "Add Pair")
        title.font = NSFont.boldSystemFont(ofSize: NSFont.systemFontSize)

        fill(projectPopup, prompt: "Choose a project", loading: "Loading projects…", titles: projects.map(PairsPane.title(of:)))
        fill(servicePopup, prompt: "Choose a service", loading: "Loading services…", titles: services.map(\.name))
        for popup in [projectPopup, servicePopup] {
            popup.target = self
            popup.action = #selector(choiceChanged)
            popup.widthAnchor.constraint(equalToConstant: 300).isActive = true
        }
        nameField.delegate = self
        nameField.placeholderString = "Customer — Service"
        nameField.lineBreakMode = .byTruncatingMiddle
        nameField.widthAnchor.constraint(equalToConstant: 300).isActive = true
        message.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        message.textColor = .secondaryLabelColor
        message.preferredMaxLayoutWidth = 300
        message.isHidden = true
        addButton.bezelStyle = .push
        addButton.keyEquivalent = "\r"
        addButton.target = self
        addButton.action = #selector(add)
        addButton.isEnabled = false

        let grid = NSGridView(views: [
            [NSTextField(labelWithString: "Project:"), projectPopup],
            [NSTextField(labelWithString: "Service:"), servicePopup],
            [NSTextField(labelWithString: "Name:"), nameField],
            [NSGridCell.emptyContentView, message],
            [NSGridCell.emptyContentView, addButton],
        ])
        grid.rowSpacing = 8
        grid.columnSpacing = 8
        grid.rowAlignment = .firstBaseline
        grid.column(at: 0).xPlacement = .trailing
        grid.row(at: 3).isHidden = true
        grid.row(at: 4).topPadding = 8
        grid.cell(for: addButton)?.xPlacement = .trailing

        let stack = NSStackView(views: [title, grid])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        view = stack
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        view.window?.makeFirstResponder(projectPopup)
    }

    func controlTextDidChange(_ obj: Notification) {
        nameEdited = !nameField.stringValue.isEmpty
        update()
    }

    @objc private func choiceChanged() {
        update()
    }

    private func update() {
        guard let project = selected(projectPopup, from: projects),
              let service = selected(servicePopup, from: services)
        else {
            addButton.isEnabled = false
            showMessage(nil)
            return
        }
        let suggested = FavoritesStore.suggestedLabel(project: project, service: service)
        nameField.placeholderString = suggested
        if !nameEdited {
            nameField.stringValue = suggested
        }
        if let pair = existing.first(where: { $0.projectId == project.id && $0.serviceId == service.id }) {
            addButton.isEnabled = false
            showMessage("\(pair.label) is already in the menu.")
            return
        }
        addButton.isEnabled = true
        let name = chosenName(suggested: suggested)
        showMessage(existing.contains { $0.label == name } ? "Another pair is also named \(name)." : nil)
    }

    @objc private func add() {
        guard addButton.isEnabled,
              let project = selected(projectPopup, from: projects),
              let service = selected(servicePopup, from: services)
        else { return }
        let name = chosenName(suggested: FavoritesStore.suggestedLabel(project: project, service: service))
        onAdd?(FavoritePair(label: name, projectId: project.id, serviceId: service.id))
    }

    private func chosenName(suggested: String) -> String {
        let typed = nameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? suggested : typed
    }

    private func showMessage(_ text: String?) {
        message.stringValue = text ?? ""
        (message.superview as? NSGridView)?.cell(for: message)?.row?.isHidden = text == nil
    }

    private func fill(_ popup: NSPopUpButton, prompt: String, loading: String, titles: [String]) {
        popup.autoenablesItems = false
        popup.removeAllItems()
        popup.addItem(withTitle: titles.isEmpty ? loading : prompt)
        popup.lastItem?.tag = -1
        popup.lastItem?.isEnabled = false
        for (index, title) in titles.enumerated() {
            popup.addItem(withTitle: title)
            popup.lastItem?.tag = index
        }
        popup.isEnabled = !titles.isEmpty
    }

    private func selected<T>(_ popup: NSPopUpButton, from values: [T]) -> T? {
        guard let item = popup.selectedItem, values.indices.contains(item.tag) else { return nil }
        return values[item.tag]
    }
}
