import AppKit

/// Settings tab for the mite account and API key. Connect checks them against mite and loads projects and services.
final class ConnectionPane: SettingsPane {
    var onCatalogLoaded: (([MiteProject], [MiteService]) -> Void)?

    private let accountField = NSTextField()
    private let apiKeyField = NSSecureTextField()
    private let connectButton = NSButton(title: "Connect", target: nil, action: nil)
    private lazy var messageView = footnote("")
    private var isLoading = false

    override func build() {
        title = "Connection"
        accountField.placeholderString = "your-account"
        accountField.widthAnchor.constraint(equalToConstant: 240).isActive = true
        apiKeyField.widthAnchor.constraint(equalToConstant: 240).isActive = true
        connectButton.bezelStyle = .push
        connectButton.target = self
        connectButton.action = #selector(connect)
        accountField.target = self
        accountField.action = #selector(connect)
        apiKeyField.target = self
        apiKeyField.action = #selector(connect)

        addRow("Account:", accountField)
        addRow(nil, footnote("The first part of your-account.mite.de."))
        addRow("API key:", apiKeyField)
        addRow(nil, footnote("Find it in mite under your user settings. It is saved in the Keychain."))
        addGroupSpacing()
        addRow(nil, connectButton)
        addRow(nil, messageView)
        hideRow(of: messageView)
    }

    override func reload() {
        accountField.stringValue = (try? FavoritesStore.load().account) ?? ""
        apiKeyField.stringValue = ""
        apiKeyField.placeholderString = Keychain.load() != nil ? "Saved in the Keychain" : "API key"
        if !isLoading {
            hideRow(of: messageView)
        }
    }

    @objc private func connect() {
        guard !isLoading else { return }
        view.window?.makeFirstResponder(nil)
        guard let account = FavoritesStore.normalizeAccount(accountField.stringValue) else {
            show("Enter the account, such as your-account from your-account.mite.de.", in: messageView, isError: true)
            return
        }
        let typedKey = apiKeyField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if typedKey.isEmpty && Keychain.load() == nil {
            show("Enter the API key from your mite user settings.", in: messageView, isError: true)
            return
        }
        do {
            if !typedKey.isEmpty {
                try Keychain.save(typedKey)
                apiKeyField.stringValue = ""
                apiKeyField.placeholderString = "Saved in the Keychain"
            }
            try FavoritesStore.setAccount(account)
            accountField.stringValue = account
            onConfigChanged?()
        } catch {
            show(error.localizedDescription, in: messageView, isError: true)
            return
        }

        let client: MiteClient
        do {
            client = try MiteClient.make()
        } catch {
            show(error.localizedDescription, in: messageView, isError: true)
            return
        }

        isLoading = true
        connectButton.isEnabled = false
        connectButton.title = "Connecting…"
        show("Loading projects and services from mite…", in: messageView)
        Task {
            do {
                async let projects = client.projects()
                async let services = client.services()
                let loaded = try await (projects, services)
                DispatchQueue.main.async {
                    self.finishLoad(.success(loaded))
                }
            } catch {
                DispatchQueue.main.async {
                    self.finishLoad(.failure(error))
                }
            }
        }
    }

    private func finishLoad(_ result: Result<([MiteProject], [MiteService]), Error>) {
        isLoading = false
        connectButton.isEnabled = true
        connectButton.title = "Connect"
        switch result {
        case let .success((projects, services)):
            onCatalogLoaded?(projects, services)
            show("Connected. Loaded \(projects.count) projects and \(services.count) services.", in: messageView)
        case let .failure(error):
            show(error.localizedDescription, in: messageView, isError: true)
        }
    }
}
