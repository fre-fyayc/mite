import AppKit

/// The morning reminder: on the first log-on of a weekday, ask whether to start working time.
/// It owns the first log-on time and the handled day in UserDefaults. The decision itself is
/// `WorkdayMath.shouldRemindToStart`.
final class StartReminder {
    private enum Key {
        static let firstLogonDay = "firstLogonDay"
        static let firstLogonAt = "firstLogonAt"
        static let handledDay = "startReminderHandledDay"
    }

    /// False while the app is busy with mite. Asked before the question and again after it.
    var canAsk: () -> Bool = { true }
    /// The working-time clock as it is now, after the 10:45 limit and midnight are applied.
    var currentWorkday: (Date) -> Workday? = { _ in nil }
    /// Starts working time from the given moment.
    var start: (Date) -> Void = { _ in }

    private let defaults: UserDefaults
    private var showing = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Saves the first log-on of the day, then asks to start working time when the reminder applies.
    /// `fromWake` is a launch or wake, which can happen on the lock screen. When the reminder counts from the unlock,
    /// those are skipped while the screen is locked, and the unlock notification follows.
    func noteLogon(fromWake: Bool = false, now: Date = Date()) {
        if fromWake, Self.screenIsLocked(), (try? FavoritesStore.load())?.reminderFromUnlock == true {
            return
        }
        let today = WorkdayMath.dayString(from: now)
        if defaults.string(forKey: Key.firstLogonDay) != today {
            defaults.set(today, forKey: Key.firstLogonDay)
            defaults.set(now, forKey: Key.firstLogonAt)
        }
        DispatchQueue.main.async { [weak self] in
            self?.offer()
        }
    }

    /// Starting working time from the menu also answers the reminder for today.
    func markHandled(now: Date) {
        defaults.set(WorkdayMath.dayString(from: now), forKey: Key.handledDay)
    }

    private func applies(now: Date) -> Bool {
        guard canAsk(), !showing else { return false }
        return WorkdayMath.shouldRemindToStart(
            workday: currentWorkday(now),
            now: now,
            handledDay: defaults.string(forKey: Key.handledDay),
            enabled: (try? FavoritesStore.load())?.startReminder ?? true
        )
    }

    private func firstLogon(now: Date) -> Date {
        guard defaults.string(forKey: Key.firstLogonDay) == WorkdayMath.dayString(from: now),
              let date = defaults.object(forKey: Key.firstLogonAt) as? Date,
              date <= now
        else { return now }
        return date
    }

    private func offer() {
        guard applies(now: Date()) else { return }
        showing = true
        let time = DateFormatter.localizedString(from: firstLogon(now: Date()), dateStyle: .none, timeStyle: .short)
        let alert = Components.alert("Start working time?", message: "You first logged on at \(time). Working time counts from then.")
        alert.addButton(withTitle: "Start from \(time)")
        alert.addButton(withTitle: "Later")
        alert.addButton(withTitle: "Not Today")
        let response = alert.runModal()
        showing = false
        // The state may have changed while the dialog was open, for example a start from the menu.
        let now = Date()
        switch response {
        case .alertFirstButtonReturn:
            guard applies(now: now) else { return }
            start(firstLogon(now: now))
            markHandled(now: now)
        case .alertThirdButtonReturn:
            markHandled(now: now)
        default:
            break
        }
    }

    private static func screenIsLocked() -> Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return session["CGSSessionScreenIsLocked"] as? Bool ?? false
    }
}
