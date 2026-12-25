import Foundation

/// One stretch of working time without a break. `end` is nil while it runs.
struct WorkSpan: Codable, Equatable {
    var start: Date
    var end: Date?
}

/// The text of the times entry: start, breaks, and end of one day.
enum WorkTimes {
    /// `08:12–` while running, `08:12–, Pause 12:05–` while paused, `08:12–17:03, Pause 12:05–12:40` once stopped.
    /// Breaks that start and end in the same minute are left out. Nil when the start is not known.
    static func note(for workday: Workday, calendar: Calendar = .current) -> String? {
        let spans = workday.spans
        guard let first = spans.first else { return nil }
        var breaks: [String] = []
        for (span, next) in zip(spans, spans.dropFirst()) {
            guard let end = span.end else { continue }
            let from = clock(end, calendar), to = clock(next.start, calendar)
            if from != to { breaks.append("\(from)–\(to)") }
        }
        var text = clock(first.start, calendar) + "–"
        if let end = spans.last?.end {
            if workday.phase == .stopped {
                text += clock(end, calendar)
            } else {
                breaks.append(clock(end, calendar) + "–")
            }
        }
        return breaks.isEmpty ? text : "\(text), Pause \(breaks.joined(separator: ", "))"
    }

    private static func clock(_ date: Date, _ calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }
}

/// The times of recent days and whether mite has them. It outlives the working-time clock, so times that could not
/// be sent, for example without a network, are sent later.
struct TimesLog: Codable, Equatable {
    struct Day: Codable, Equatable {
        var day: String
        var spans: [WorkSpan]
        var note: String
        /// The mite entry that holds the times, once it exists.
        var entryId: Int?
        /// The note mite has. The day is unsent while it differs from `note`.
        var sentNote: String?

        var isUnsent: Bool { sentNote != note }
    }

    /// Days older than this are dropped, sent or not.
    static let daysKept = 14

    var days: [Day] = []

    var unsent: [Day] { days.filter(\.isUnsent) }
    var entryIds: Set<Int> { Set(days.compactMap(\.entryId)) }

    func day(_ day: String) -> Day? {
        days.first { $0.day == day }
    }

    /// Takes over the clock's times. An earlier day that was never recorded stays out, so turning the setting on
    /// does not write into the past.
    mutating func record(_ workday: Workday, now: Date, calendar: Calendar = .current) {
        if let oldest = calendar.date(byAdding: .day, value: -Self.daysKept, to: now) {
            let limit = WorkdayMath.dayString(from: oldest, calendar: calendar)
            days.removeAll { $0.day < limit }
        }
        guard let note = WorkTimes.note(for: workday, calendar: calendar) else { return }
        if let index = days.firstIndex(where: { $0.day == workday.day }) {
            guard days[index].note != note else { return }
            days[index].note = note
            days[index].spans = workday.spans
        } else if !WorkdayMath.isPast(workday, now: now, calendar: calendar) {
            days.append(Day(day: workday.day, spans: workday.spans, note: note))
        }
    }

    mutating func markSent(day: String, entryId: Int, note: String) {
        guard let index = days.firstIndex(where: { $0.day == day }) else { return }
        days[index].entryId = entryId
        days[index].sentNote = note
    }

    /// Finished stretches of the same day. A clock started again after it was cleared continues from them.
    func finishedSpans(on day: String, before start: Date) -> [WorkSpan] {
        guard let spans = self.day(day)?.spans, let end = spans.last?.end, end <= start else { return [] }
        return spans
    }
}

enum TimesLogStore {
    static var fileURL: URL {
        FavoritesStore.fileURL
            .deletingLastPathComponent()
            .appendingPathComponent("times.json")
    }

    static func load() -> TimesLog {
        guard let data = try? Data(contentsOf: fileURL) else { return TimesLog() }
        return (try? decode(data)) ?? TimesLog()
    }

    static func save(_ log: TimesLog) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encode(log).write(to: fileURL, options: .atomic)
    }

    static func encode(_ log: TimesLog) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(log)
    }

    static func decode(_ data: Data) throws -> TimesLog {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(TimesLog.self, from: data)
    }
}
