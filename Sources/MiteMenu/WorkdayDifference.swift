import Foundation

/// One list of mite entries loaded for one day, with its loading state.
struct DayEntries: Equatable {
    var day: String?
    var entries: [TodayEntry] = []
    var loaded = false
    var error: String?

    /// True when the list is loaded and belongs to `day`.
    func isLoaded(for day: String) -> Bool {
        loaded && self.day == day
    }

    mutating func apply(_ entries: [TodayEntry], day: String) {
        self = DayEntries(day: day, entries: entries, loaded: true)
    }
}

/// Working time that is not booked in mite yet, worked out from plain values.
/// A clock from today counts the running project timer. A clock from an earlier day uses that day's entries only.
struct WorkdayDifference {
    var workday: Workday
    var today: DayEntries
    var past: DayEntries
    var tracker: TrackerSnapshot?
    var now: Date
    var calendar: Calendar = .current

    var isToday: Bool {
        workday.day == WorkdayMath.dayString(from: now, calendar: calendar)
    }

    /// The running project timer, when it belongs to the clock's day.
    var liveTracker: TrackerSnapshot? {
        isToday ? tracker : nil
    }

    /// The entries for the clock's day are loaded, so the difference can be shown.
    var isLoaded: Bool {
        isToday ? today.isLoaded(for: workday.day) : past.isLoaded(for: workday.day)
    }

    var error: String? {
        isToday ? today.error : past.error
    }

    /// Entries the difference is measured against. Empty until the clock's day is loaded.
    var entries: [TodayEntry] {
        if isToday { return isLoaded ? today.entries : [] }
        return past.day == workday.day ? past.entries : []
    }

    /// Whole minutes of counted working time not yet booked.
    /// `afterFinish` measures against the minutes Stop leaves once it has finished the project timer, rounded up to `increment`.
    func gapMinutes(lunchBreak: Bool, afterFinish: Bool = false, increment: Int? = nil) -> Int {
        let booked: Int
        if afterFinish, isToday {
            booked = WorkdayMath.bookedMinutesAfterFinish(
                entries: entries,
                tracker: tracker,
                pausedEntryId: workday.pausedEntryId,
                increment: increment,
                now: now
            )
        } else {
            booked = WorkdayMath.bookedMinutes(entries: entries, tracker: liveTracker, now: now)
        }
        return WorkdayMath.gapMinutes(elapsed: workday.counted(at: now, lunchBreak: lunchBreak), bookedMinutes: booked)
    }
}
