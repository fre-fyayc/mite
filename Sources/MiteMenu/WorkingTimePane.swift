import AppKit

/// Settings tab for the working-time clock: daily hours, the pairs for the difference and the times, lunch, and the morning reminder.
final class WorkingTimePane: SettingsPane, NSTextFieldDelegate {
    private let hoursField = NSTextField()
    private lazy var hoursMessage = footnote("")
    private lazy var differencePopup = popup(#selector(saveDifferencePair))
    private lazy var timesPopup = popup(#selector(saveTimesPair))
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
        timesPopup.widthAnchor.constraint(equalToConstant: Layout.valueColumn).isActive = true
        reminderStartPopup.addItems(withTitles: ["Opening the lid or waking the Mac", "Unlocking the screen"])

        addRow("Daily hours:", hoursField)
        addRow(nil, hoursMessage)
        addRow(nil, footnote("Working time in the menu bar turns red after this time. Leave it empty for no target."))
        addRow("Add the difference to:", differencePopup)
        addRow(nil, footnote("The time worked but not booked on projects goes to this pair, in exact minutes, with the note “Working time”."))
        addRow("Save the times to:", timesPopup)
        addRow(nil, footnote("Start, breaks, and end of the day go to one entry with 0 minutes, such as “08:12–17:03, Pause 12:05–12:40”."))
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
        fillPairPopups(config: config)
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
        fillPairPopups(config: try? FavoritesStore.load())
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
        let pair = selectedPair(in: differencePopup)
        saveConfig(reportingIn: message) { config in
            config.differenceProjectId = pair?.projectId
            config.differenceServiceId = pair?.serviceId
        }
    }

    @objc private func saveTimesPair() {
        let pair = selectedPair(in: timesPopup)
        saveConfig(reportingIn: message) { config in
            config.timesProjectId = pair?.projectId
            config.timesServiceId = pair?.serviceId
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

    private func fillPairPopups(config: AppConfig?) {
        pairs = config?.pairs ?? []
        fill(differencePopup, selecting: config?.differencePair)
        fill(timesPopup, selecting: config?.timesPair)
    }

    private func fill(_ popup: NSPopUpButton, selecting current: FavoritePair?) {
        popup.removeAllItems()
        if pairs.isEmpty {
            popup.addItem(withTitle: "Add a pair first")
            popup.lastItem?.tag = -1
            popup.lastItem?.isEnabled = false
            return
        }
        popup.addItem(withTitle: "None")
        popup.lastItem?.tag = -1
        for (index, pair) in pairs.enumerated() {
            let title = pair.label.trimmingCharacters(in: .whitespacesAndNewlines)
            popup.addItem(withTitle: title.isEmpty ? "(untitled)" : title)
            popup.lastItem?.tag = index
        }
        if let current, let index = pairs.firstIndex(of: current) {
            popup.selectItem(withTag: index)
        }
    }

    private func selectedPair(in popup: NSPopUpButton) -> FavoritePair? {
        guard let item = popup.selectedItem, pairs.indices.contains(item.tag) else { return nil }
        return pairs[item.tag]
    }
}
