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
