import AppKit
import ServiceManagement

/// Settings tab for starting with the Mac and the shortcut that opens the menu.
final class GeneralPane: SettingsPane {
    /// Called after the shortcut is turned on or off, so the app can register it.
    var onShortcutChanged: ((Bool) -> Void)?

    private lazy var loginBox = checkbox("Open mite menu at login", #selector(toggleLogin))
    private lazy var loginMessage = footnote("")
    private lazy var loginButton = Components.smallButton("Open Login Items Settings", target: self, action: #selector(openLoginItems))
    private lazy var shortcutBox = checkbox("Open the menu with \(GlobalShortcut.display) from any app", #selector(toggleShortcut))
    private lazy var shortcutMessage = footnote("")

    override func build() {
        title = "General"
        // Messages sit above the footnotes, so the group spacing lands on a row that is always shown.
        addRow("Startup:", loginBox)
        addRow(nil, loginMessage)
        addRow(nil, loginButton)
        addRow(nil, footnote("The morning reminder needs mite menu running when you log on."))
        addGroupSpacing()
        addRow("Shortcut:", shortcutBox)
        addRow(nil, shortcutMessage)
        addRow(nil, footnote("While the menu is open, 1 to 9 start the first nine pairs."))
        hideRow(of: loginMessage)
        hideRow(of: loginButton)
        hideRow(of: shortcutMessage)
    }

    override func reload() {
        updateLogin()
        shortcutBox.state = (try? FavoritesStore.load())?.globalShortcut ?? true ? .on : .off
        hideRow(of: shortcutMessage)
    }

    private func updateLogin() {
        let status = SMAppService.mainApp.status
        loginBox.state = status == .enabled || status == .requiresApproval ? .on : .off
        if status == .requiresApproval {
            show("macOS needs your approval. Turn on mite menu in Login Items.", in: loginMessage)
            grid.cell(for: loginButton)?.row?.isHidden = false
        } else {
            hideRow(of: loginMessage)
            hideRow(of: loginButton)
        }
        fitWindow()
    }

    @objc private func toggleLogin() {
        do {
            if loginBox.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            updateLogin()
        } catch {
            updateLogin()
            show("Unable to change Open at Login. \(error.localizedDescription)", in: loginMessage, isError: true)
        }
    }

    @objc private func openLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }

    @objc private func toggleShortcut() {
        let on = shortcutBox.state == .on
        guard saveConfig(reportingIn: shortcutMessage, { $0.globalShortcut = on }) else {
            shortcutBox.state = on ? .off : .on
            return
        }
        hideRow(of: shortcutMessage)
        onShortcutChanged?(on)
    }

    /// Shown when another app already uses the shortcut.
    func showShortcutTaken() {
        show("Another app already uses \(GlobalShortcut.display). Quit it, or turn this off.", in: shortcutMessage, isError: true)
    }
}
