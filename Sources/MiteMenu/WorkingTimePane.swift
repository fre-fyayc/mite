import AppKit

/// Settings tab for the working-time clock: daily hours, the pair for the difference, lunch, and the morning reminder.
final class WorkingTimePane: SettingsPane, NSTextFieldDelegate {
    private let hoursField = NSTextField()
    private lazy var hoursMessage = footnote("")
    private lazy var differencePopup = popup(#selector(saveDifferencePair))
    private lazy var lunchBox = checkbox("Deduct a 30-minute lunch break after 6 hours", #selector(toggleLunchBreak))
    private lazy var reminderBox = checkbox("Ask to start working time on weekdays", #selector(toggleReminder))
    private lazy var reminderStartPopup = popup(#selector(saveReminderStart))
    private lazy var message = footnote("")
    private var pairs: [FavoritePair] = []

    override func build() {
        title = "Working Time"
        hoursField.placeholderString = "8 or 7:30"
        hoursField.widthAnchor.constraint(equalToConstant: Layout.shortField).isActive = true
        hoursField.target = self
        hoursField.action = #selector(saveHours)
        hoursField.delegate = self
        differencePopup.widthAnchor.constraint(equalToConstant: Layout.valueColumn).isActive = true
        reminderStartPopup.addItems(withTitles: ["Opening the lid or waking the Mac", "Unlocking the screen"])

        addRow("Daily hours:", hoursField)
        addRow(nil, hoursMessage)
        addRow(nil, footnote("Working time in the menu bar turns red after this time. Leave it empty for no target."))
        addRow("Add the difference to:", differencePopup)
        addRow(nil, footnote("The time worked but not booked on projects goes to this pair, in exact minutes, with the note “Working time”."))
        addGroupSpacing()
        addRow("Lunch:", lunchBox)
        addRow(nil, footnote("Project time in mite is not changed."))
        addGroupSpacing()
        addRow("Morning reminder:", reminderBox)
        addRow("Count from:", reminderStartPopup)
        addRow(nil, message)
        hideRow(of: hoursMessage)
        hideRow(of: message)
    }

    override func reload() {
        let config = try? FavoritesStore.load()
        if let minutes = config?.standardMinutes, minutes > 0 {
            hoursField.stringValue = WorkdayMath.formatHoursField(minutes)
        } else {
            hoursField.stringValue = ""
        }
        fillDifferencePopup(config: config)
        lunchBox.state = config?.lunchBreak == true ? .on : .off
        reminderBox.state = (config?.startReminder ?? true) ? .on : .off
        reminderStartPopup.selectItem(at: config?.reminderFromUnlock == true ? 1 : 0)
        reminderStartPopup.isEnabled = reminderBox.state == .on
        hideRow(of: hoursMessage)
        hideRow(of: message)
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        // Pairs may have been added on the Pairs tab.
        fillDifferencePopup(config: try? FavoritesStore.load())
    }

    /// Saves the daily hours when the field loses focus, as well as on Return.
    func controlTextDidEndEditing(_ obj: Notification) {
        saveHours()
    }

    @objc private func saveHours() {
        let raw = hoursField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let minutes: Int?
        if raw.isEmpty {
            minutes = nil
        } else if let parsed = WorkdayMath.parseHours(raw) {
            minutes = parsed
        } else {
            show("Enter hours as 8, 7.5, or 7:30.", in: hoursMessage, isError: true)
            return
        }
        let current = (try? FavoritesStore.load())?.standardMinutes
        if current != minutes {
            guard saveConfig(reportingIn: hoursMessage, { $0.standardMinutes = minutes }) else { return }
        }
        if let minutes {
            hoursField.stringValue = WorkdayMath.formatHoursField(minutes)
        }
        hideRow(of: hoursMessage)
        fitWindow()
    }

    @objc private func saveDifferencePair() {
        let pair = selectedPair()
        saveConfig(reportingIn: message) { config in
            config.differenceProjectId = pair?.projectId
            config.differenceServiceId = pair?.serviceId
        }
    }

    @objc private func toggleLunchBreak() {
        let on = lunchBox.state == .on
        if !saveConfig(reportingIn: message, { $0.lunchBreak = on }) {
            lunchBox.state = on ? .off : .on
        }
    }

    @objc private func toggleReminder() {
        let on = reminderBox.state == .on
        if saveConfig(reportingIn: message, { $0.startReminder = on }) {
            reminderStartPopup.isEnabled = on
        } else {
            reminderBox.state = on ? .off : .on
        }
    }

    /// It only changes the time the morning reminder offers.
    @objc private func saveReminderStart() {
        let fromUnlock = reminderStartPopup.indexOfSelectedItem == 1
        saveConfig(reportingIn: message) { $0.reminderFromUnlock = fromUnlock }
    }

    private func fillDifferencePopup(config: AppConfig?) {
        pairs = config?.pairs ?? []
        differencePopup.removeAllItems()
        if pairs.isEmpty {
            differencePopup.addItem(withTitle: "Add a pair first")
            differencePopup.lastItem?.tag = -1
            differencePopup.lastItem?.isEnabled = false
            return
        }
        differencePopup.addItem(withTitle: "None")
        differencePopup.lastItem?.tag = -1
        for (index, pair) in pairs.enumerated() {
            let title = pair.label.trimmingCharacters(in: .whitespacesAndNewlines)
            differencePopup.addItem(withTitle: title.isEmpty ? "(untitled)" : title)
            differencePopup.lastItem?.tag = index
        }
        if let current = config?.differencePair, let index = pairs.firstIndex(of: current) {
            differencePopup.selectItem(withTag: index)
        }
    }

    private func selectedPair() -> FavoritePair? {
        guard let item = differencePopup.selectedItem, pairs.indices.contains(item.tag) else { return nil }
        return pairs[item.tag]
    }
}
