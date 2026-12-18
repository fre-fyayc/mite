import AppKit

/// Settings tab for adding pairs to the menu and for how Finish rounds project time.
final class PairsPane: SettingsPane {
    private let projectPopup = NSPopUpButton()
    private let servicePopup = NSPopUpButton()
    private let addButton = NSButton(title: "Add Pair", target: nil, action: nil)
    private lazy var addMessage = footnote("")
    private lazy var roundUpBox = checkbox("Round the whole entry up to 15 minutes", #selector(toggleRoundUp))
    private lazy var roundMessage = footnote("")

    private var projects: [MiteProject] = []
    private var services: [MiteService] = []

    override func build() {
        title = "Pairs"
        for popup in [projectPopup, servicePopup] {
            popup.autoenablesItems = false
            popup.widthAnchor.constraint(equalToConstant: SettingsPane.valueWidth).isActive = true
        }
        addButton.bezelStyle = .push
        addButton.target = self
        addButton.action = #selector(addPair)

        addRow("Project:", projectPopup)
        addRow("Service:", servicePopup)
        addRow(nil, addButton)
        addRow(nil, addMessage)
        addRow(nil, footnote("Pairs are saved in \(FavoritesStore.displayPath). Rename, reorder, or remove them in that file. The menu reads it each time it opens."))
        let reveal = NSButton(title: "Show Config File in Finder", target: self, action: #selector(revealConfig))
        reveal.bezelStyle = .push
        reveal.controlSize = .small
        reveal.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        addRow(nil, reveal)
        addGroupSpacing()
        addRow("Finish:", roundUpBox)
        addRow(nil, footnote("Pause always keeps the exact minutes."))
        addRow(nil, roundMessage)
        hideRow(of: addMessage)
        hideRow(of: roundMessage)
        fillPopups()
    }

    override func reload() {
        let config = try? FavoritesStore.load()
        let minutes = (config?.roundUpMinutes ?? 0) > 0 ? config!.roundUpMinutes! : 15
        roundUpBox.title = "Round the whole entry up to \(minutes) minutes"
        roundUpBox.state = config?.activeRoundUpMinutes != nil ? .on : .off
        hideRow(of: addMessage)
        hideRow(of: roundMessage)
    }

    func updateCatalog(projects: [MiteProject], services: [MiteService]) {
        let projectID = selected(in: projectPopup, from: self.projects)?.id
        let serviceID = selected(in: servicePopup, from: self.services)?.id
        self.projects = projects.sorted {
            Self.title(of: $0).localizedCaseInsensitiveCompare(Self.title(of: $1)) == .orderedAscending
        }
        self.services = services.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        guard isViewLoaded else { return }
        fillPopups()
        select(projectID, in: projectPopup, ids: self.projects.map(\.id))
        select(serviceID, in: servicePopup, ids: self.services.map(\.id))
    }

    private func fillPopups() {
        fill(projectPopup, titles: projects.map(Self.title(of:)), empty: "Connect to load projects")
        fill(servicePopup, titles: services.map(\.name), empty: "Connect to load services")
        addButton.isEnabled = !projects.isEmpty && !services.isEmpty
    }

    @objc private func addPair() {
        guard let project = selected(in: projectPopup, from: projects),
              let service = selected(in: servicePopup, from: services)
        else {
            show("Connect first, then choose a project and a service.", in: addMessage, isError: true)
            return
        }
        let label = FavoritesStore.suggestedLabel(project: project, service: service)
        do {
            let pairs = try FavoritesStore.load().pairs
            if let existing = pairs.first(where: { $0.projectId == project.id && $0.serviceId == service.id }) {
                show("\(existing.label) is already in the menu.", in: addMessage)
                return
            }
            let labelTaken = pairs.contains { $0.label == label }
            try FavoritesStore.addPair(FavoritePair(label: label, projectId: project.id, serviceId: service.id))
            onConfigChanged?()
            show(labelTaken
                ? "Added \(label). Another pair has that name, so rename one in the config file."
                : "Added \(label) to the menu.", in: addMessage)
        } catch {
            show(error.localizedDescription, in: addMessage, isError: true)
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
            show(error.localizedDescription, in: addMessage, isError: true)
        }
    }

    private func fill(_ popup: NSPopUpButton, titles: [String], empty: String) {
        popup.removeAllItems()
        if titles.isEmpty {
            popup.addItem(withTitle: empty)
            popup.lastItem?.tag = -1
            popup.lastItem?.isEnabled = false
            return
        }
        for (index, title) in titles.enumerated() {
            popup.addItem(withTitle: title)
            popup.lastItem?.tag = index
        }
    }

    private func selected<T>(in popup: NSPopUpButton, from values: [T]) -> T? {
        guard let item = popup.selectedItem, item.isEnabled, values.indices.contains(item.tag) else { return nil }
        return values[item.tag]
    }

    private func select(_ id: Int?, in popup: NSPopUpButton, ids: [Int]) {
        guard let id, let index = ids.firstIndex(of: id) else { return }
        popup.selectItem(withTag: index)
    }

    private static func title(of project: MiteProject) -> String {
        let customer = project.customerName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return customer.isEmpty ? project.name : "\(customer) — \(project.name)"
    }
}
