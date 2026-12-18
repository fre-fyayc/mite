import AppKit

enum SettingsTab: Int, CaseIterable {
    case general
    case connection
    case pairs
    case workingTime

    var title: String {
        switch self {
        case .general: "General"
        case .connection: "Connection"
        case .pairs: "Pairs"
        case .workingTime: "Working Time"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .connection: "person.crop.circle"
        case .pairs: "list.bullet"
        case .workingTime: "clock"
        }
    }
}

/// The Settings window: one toolbar tab per topic, each as tall as its content. Changes apply at once.
final class SettingsWindowController: NSWindowController, NSWindowDelegate, @unchecked Sendable {
    var onCatalogUpdated: (([MiteProject], [MiteService]) -> Void)?
    /// Called after any setting is saved, so the menu bar can update.
    var onConfigChanged: (() -> Void)?
    /// Called when the global shortcut is turned on or off. Returns false when it could not be registered.
    var onShortcutChanged: ((Bool) -> Bool)?

    private let general = GeneralPane()
    private let connection = ConnectionPane()
    private let pairs = PairsPane()
    private let workingTime = WorkingTimePane()
    private let tabs = SettingsTabsController()
    private var didPlace = false

    private var panes: [SettingsPane] { [general, connection, pairs, workingTime] }

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: Layout.settingsWidth, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.toolbarStyle = .preference
        super.init(window: window)
        window.delegate = self

        tabs.tabStyle = .toolbar
        for (tab, pane) in zip(SettingsTab.allCases, panes) {
            _ = pane.view
            let item = NSTabViewItem(viewController: pane)
            item.label = tab.title
            item.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.title)
            tabs.addTabViewItem(item)
            pane.onConfigChanged = { [weak self] in self?.onConfigChanged?() }
        }
        pairs.onShowTab = { [weak self] tab in self?.select(tab) }
        general.onShortcutChanged = { [weak self] on in
            if self?.onShortcutChanged?(on) == false {
                self?.general.showShortcutTaken()
            }
        }
        connection.onCatalogLoaded = { [weak self] projects, services in
            self?.pairs.updateCatalog(projects: projects, services: services)
            self?.onCatalogUpdated?(projects, services)
        }
        window.contentViewController = tabs
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// Opens Settings, on `tab` when given, otherwise on the tab used last.
    func show(projects: [MiteProject], services: [MiteService], tab: SettingsTab? = nil) {
        guard let window else { return }
        if !projects.isEmpty || !services.isEmpty {
            updateCatalog(projects: projects, services: services)
        }
        if !window.isVisible {
            panes.forEach { $0.reload() }
        }
        if let tab {
            tabs.selectedTabViewItemIndex = tab.rawValue
        }
        tabs.fitSelectedPane()
        if !didPlace {
            window.center()
            didPlace = true
        }
        window.makeKeyAndOrderFront(nil)
        activateApp()
        // Settings opens calm: no field is focused until the person clicks or presses Tab.
        window.makeFirstResponder(nil)
    }

    func updateCatalog(projects: [MiteProject], services: [MiteService]) {
        pairs.updateCatalog(projects: projects, services: services)
    }

    func select(_ tab: SettingsTab) {
        tabs.selectedTabViewItemIndex = tab.rawValue
    }

    /// Picks up edits made to the config file in another app while Settings was in the background.
    func windowDidBecomeKey(_ notification: Notification) {
        pairs.reloadIfChanged()
    }

    /// For the snapshot mode.
    var pairsPane: PairsPane { pairs }

    /// Saves a field that is still being edited, such as the daily hours.
    func windowWillClose(_ notification: Notification) {
        window?.makeFirstResponder(nil)
    }
}

/// Resizes the window to each tab, titles it with the tab, and keeps it free of an initial focus ring.
final class SettingsTabsController: NSTabViewController {
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        fitSelectedPane()
        view.window?.makeFirstResponder(nil)
    }

    func fitSelectedPane() {
        guard tabViewItems.indices.contains(selectedTabViewItemIndex) else { return }
        let item = tabViewItems[selectedTabViewItemIndex]
        // The window title names the tab, like System Settings.
        view.window?.title = item.label
        (item.viewController as? SettingsPane)?.fitWindow()
    }
}
