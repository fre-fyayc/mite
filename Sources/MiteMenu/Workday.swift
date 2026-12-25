import Foundation

struct Workday: Equatable {
    enum Phase: String, Equatable {
        case running
        case paused
        case stopped
    }

    var day: String
    var accumulated: TimeInterval
    var runningSince: Date?
    var phase: Phase
    /// Set when the day continues after the automatic stop, so the clock is not stopped again.
    var limitLifted = false
    /// Set when Stop ends the day. That day cannot be resumed.
    var dayFinished = false
    /// mite entry whose timer was paused together with working time. Resuming working time starts it again.
    var pausedEntryId: Int?
    /// The stretches worked, with the breaks between them. Empty when a clock from an older version was already
    /// paused once, so its start is not known.
    var spans: [WorkSpan] = []

    /// `earlier` holds stretches of the same day from before the clock was cleared. They only count for the times.
    static func started(now: Date, earlier: [WorkSpan] = [], calendar: Calendar = .current) -> Workday {
        Workday(
            day: WorkdayMath.dayString(from: now, calendar: calendar),
            accumulated: 0,
            runningSince: now,
            phase: .running,
            spans: earlier + [WorkSpan(start: now)]
        )
    }

    func elapsed(at now: Date) -> TimeInterval {
        let running = runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0
        return max(0, accumulated + running)
    }

    /// Elapsed time that counts as working time. With the lunch break on, 30 minutes are left out after 6 hours.
    func counted(at now: Date, lunchBreak: Bool) -> TimeInterval {
        let elapsed = elapsed(at: now)
        return elapsed - WorkdayMath.lunchDeduction(elapsed: elapsed, enabled: lunchBreak)
    }

    func pausing(at now: Date) -> Workday {
        guard phase == .running else { return self }
        var copy = self
        copy.accumulated = elapsed(at: now)
        copy.runningSince = nil
        copy.phase = .paused
        copy.closeSpan(at: now)
        return copy
    }

    func stopping(at now: Date) -> Workday {
        var copy = pausing(at: now)
        copy.phase = .stopped
        copy.dayFinished = true
        copy.pausedEntryId = nil
        return copy
    }

    func resuming(at now: Date) -> Workday {
        guard phase != .running, !dayFinished else { return self }
        var copy = self
        copy.runningSince = now
        copy.phase = .running
        copy.pausedEntryId = nil
        if !copy.spans.isEmpty {
            copy.spans.append(WorkSpan(start: now))
        }
        if copy.accumulated >= WorkdayMath.maximumDuration {
            copy.limitLifted = true
        }
        return copy
    }

    /// Stops a running clock at 10 hours and 45 minutes. Time after that moment is left out.
    func stoppingAtLimit() -> Workday {
        guard phase == .running, let runningSince, !limitLifted else { return self }
        var copy = self
        copy.closeSpan(at: runningSince.addingTimeInterval(max(0, WorkdayMath.maximumDuration - accumulated)))
        copy.accumulated = WorkdayMath.maximumDuration
        copy.runningSince = nil
        copy.phase = .stopped
        return copy
    }

    private mutating func closeSpan(at end: Date) {
        guard let last = spans.indices.last, spans[last].end == nil else { return }
        spans[last].end = max(end, spans[last].start)
    }
}

enum WorkdayMath {
    /// mite note used to find the one entry that holds the unbooked difference.
    static let differenceNote = "Working time"

    /// A forgotten clock stops after 10 hours and 45 minutes.
    static let maximumDuration: TimeInterval = (10 * 60 + 45) * 60

    /// The automatic lunch break is taken out once the clock passes 6 hours.
    static let lunchThreshold: TimeInterval = 6 * 3600
    static let lunchDuration: TimeInterval = 30 * 60

    /// Time left out for lunch. It grows with the clock after 6 hours, so counted time waits at 6:00 for half an hour and never jumps back. Manual pauses are not credited.
    static func lunchDeduction(elapsed: TimeInterval, enabled: Bool) -> TimeInterval {
        guard enabled else { return 0 }
        return min(lunchDuration, max(0, elapsed - lunchThreshold))
    }

    static func dayString(from date: Date, calendar: Calendar = .current) -> String {
        DayFormatter.withFormatter(for: calendar) { $0.string(from: date) }
    }

    static func parseDay(_ day: String, calendar: Calendar = .current) -> Date? {
        DayFormatter.withFormatter(for: calendar) { $0.date(from: day) }
    }

    static func startOfDay(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// A running clock keeps going through idle time, sleep, and midnight. It stops on its own after 10 hours and 45 minutes. A paused or stopped clock from an earlier day stays finished.
    static func normalizing(_ stored: Workday, now: Date, calendar: Calendar = .current) -> Workday {
        if stored.phase == .running, !stored.limitLifted, stored.elapsed(at: now) >= maximumDuration {
            return stored.stoppingAtLimit()
        }
        let today = dayString(from: now, calendar: calendar)
        guard stored.day != today else { return stored }
        if stored.phase == .running {
            return stored
        }
        var finished = stored
        finished.runningSince = nil
        finished.phase = .stopped
        return finished
    }

    /// The clock reached 10 hours and 45 minutes on its own.
    static func stoppedAtLimit(_ workday: Workday) -> Bool {
        workday.phase == .stopped && !workday.limitLifted && workday.accumulated >= maximumDuration
    }

    static func isPast(_ workday: Workday, now: Date, calendar: Calendar = .current) -> Bool {
        workday.day != dayString(from: now, calendar: calendar)
    }

    /// Short label for a clock that is still on screen after its day ended. Nil for today.
    static func dayPhrase(for day: String, now: Date, calendar: Calendar = .current) -> String? {
        guard let date = parseDay(day, calendar: calendar) else { return nil }
        if calendar.isDate(date, inSameDayAs: now) { return nil }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: startOfDay(now, calendar: calendar)),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "yesterday"
        }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = calendar.locale
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("dMMM")
        return formatter.string(from: date)
    }

    /// True when a weekday has no working time started yet and the morning reminder was not answered today.
    static func shouldRemindToStart(
        workday: Workday?,
        now: Date,
        handledDay: String?,
        enabled: Bool,
        calendar: Calendar = .current
    ) -> Bool {
        guard enabled, !calendar.isDateInWeekend(now) else { return false }
        let today = dayString(from: now, calendar: calendar)
        guard handledDay != today else { return false }
        guard let workday else { return true }
        return workday.phase != .running && workday.day != today
    }

    static func isOvertime(elapsed: TimeInterval, standardMinutes: Int?) -> Bool {
        guard let standardMinutes, standardMinutes > 0 else { return false }
        return elapsed >= Double(standardMinutes * 60)
    }

    /// Whole minutes of working time that are not already booked. Partial minutes are left out.
    static func gapMinutes(elapsed: TimeInterval, bookedMinutes: Int) -> Int {
        let worked = max(0, Int(elapsed / 60))
        return max(0, worked - max(0, bookedMinutes))
    }

    /// Minutes already stored in mite, plus the current project run when it is not in those totals yet.
    static func bookedMinutes(entries: [TodayEntry], tracker: TrackerSnapshot?, now: Date) -> Int {
        let stored = entries.reduce(0) { $0 + max(0, $1.minutes) }
        guard let tracker else { return stored }
        let live = max(0, Int(now.timeIntervalSince(tracker.since) / 60))
        let runningTotal = max(0, tracker.minutesAlready) + live
        if let entry = entries.first(where: { $0.id == tracker.entryId }) {
            return stored + max(0, runningTotal - max(0, entry.minutes))
        }
        return stored + runningTotal
    }

    /// Booked minutes once Stop has finished the project timer. A running timer, or the entry paused with working time, rounds up to the next full block.
    static func bookedMinutesAfterFinish(
        entries: [TodayEntry],
        tracker: TrackerSnapshot?,
        pausedEntryId: Int?,
        increment: Int?,
        now: Date
    ) -> Int {
        guard let increment, increment > 0 else {
            return bookedMinutes(entries: entries, tracker: tracker, now: now)
        }
        if let tracker {
            let rounded = MinuteRounding.ceil(already: tracker.minutesAlready, since: tracker.since, increment: increment, now: now)
            let finished = TrackerSnapshot(entryId: tracker.entryId, since: now, minutesAlready: rounded, headline: tracker.headline, note: tracker.note)
            return bookedMinutes(entries: entries, tracker: finished, now: now)
        }
        guard let pausedEntryId else { return bookedMinutes(entries: entries, tracker: nil, now: now) }
        let rounded = entries.map { entry -> TodayEntry in
            guard entry.id == pausedEntryId, !entry.locked else { return entry }
            var copy = TodayEntry(
                id: entry.id,
                minutes: MinuteRounding.ceil(minutes: entry.minutes, increment: increment),
                note: entry.note,
                headline: entry.headline,
                locked: entry.locked
            )
            copy.projectId = entry.projectId
            copy.serviceId = entry.serviceId
            return copy
        }
        return bookedMinutes(entries: rounded, tracker: nil, now: now)
    }

    static func differenceEntry(
        in entries: [TodayEntry],
        projectId: Int,
        serviceId: Int,
        runningId: Int?
    ) -> TodayEntry? {
        entries.first {
            $0.projectId == projectId
                && $0.serviceId == serviceId
                && $0.note == differenceNote
                && !$0.locked
                && $0.id != runningId
        }
    }

    /// Daily target as `8:00`.
    static func formatTarget(_ minutes: Int) -> String {
        let hours = max(0, minutes) / 60
        let mins = max(0, minutes) % 60
        return String(format: "%d:%02d", hours, mins)
    }

    /// Value shown in the settings field. Whole hours stay a plain number.
    static func formatHoursField(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = abs(minutes % 60)
        if mins == 0 { return String(hours) }
        return String(format: "%d:%02d", hours, mins)
    }

    /// Reads `8`, `7.5`, `7,5`, `7:30`, or `8h`. Empty input is handled by the caller. Zero and values above 24 hours are rejected.
    static func parseHours(_ raw: String) -> Int? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if text.hasSuffix("hours") {
            text.removeLast(5)
        } else if text.hasSuffix("hour") {
            text.removeLast(4)
        } else if text.hasSuffix("h") {
            text.removeLast(1)
        }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let minutes: Int
        if text.contains(":") {
            let parts = text.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 2,
                  let hours = Int(parts[0]),
                  let mins = Int(parts[1]),
                  hours >= 0,
                  (0 ..< 60).contains(mins)
            else { return nil }
            minutes = hours * 60 + mins
        } else {
            let normalized = text.replacingOccurrences(of: ",", with: ".")
            guard let hours = Double(normalized), hours.isFinite, hours > 0 else { return nil }
            minutes = Int((hours * 60).rounded())
        }
        guard minutes > 0, minutes <= 24 * 60 else { return nil }
        return minutes
    }
}

/// One reused `yyyy-MM-dd` formatter. The menu-bar clock formats days every second, and a new DateFormatter each time is slow.
private enum DayFormatter {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var formatter: DateFormatter?
    nonisolated(unsafe) private static var calendar: Calendar?

    static func withFormatter<T>(for calendar: Calendar, _ body: (DateFormatter) -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        if let formatter, self.calendar == calendar, formatter.timeZone == calendar.timeZone {
            return body(formatter)
        }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        self.formatter = formatter
        self.calendar = calendar
        return body(formatter)
    }
}

enum WorkdayFile {
    static func data(for workday: Workday) throws -> Data {
        var object: [String: Any] = [
            "accumulated": workday.accumulated,
            "day": workday.day,
            "phase": workday.phase.rawValue,
        ]
        if workday.dayFinished {
            object["dayFinished"] = true
        }
        if workday.limitLifted {
            object["limitLifted"] = true
        }
        if let pausedEntryId = workday.pausedEntryId {
            object["pausedEntryId"] = pausedEntryId
        }
        if let runningSince = workday.runningSince {
            object["runningSince"] = iso.string(from: runningSince)
        }
        if !workday.spans.isEmpty {
            object["spans"] = workday.spans.map { span -> [String: String] in
                var item = ["start": iso.string(from: span.start)]
                if let end = span.end { item["end"] = iso.string(from: end) }
                return item
            }
        }
        var data = try JSONSerialization.data(
            withJSONObject: object,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
        if data.last != 0x0A {
            data.append(0x0A)
        }
        return data
    }

    static func workday(from data: Data) throws -> Workday {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let day = object["day"] as? String,
              WorkdayMath.parseDay(day) != nil,
              let phaseName = object["phase"] as? String,
              let phase = Workday.Phase(rawValue: phaseName)
        else {
            throw ConfigError.unreadable("Could not read the working-time clock.")
        }
        let accumulated = seconds(object["accumulated"]) ?? 0
        let runningSince = (object["runningSince"] as? String).flatMap { iso.date(from: $0) }
        let dayFinished = object["dayFinished"] as? Bool ?? false
        let limitLifted = object["limitLifted"] as? Bool ?? false
        let pausedEntryId = object["pausedEntryId"] as? Int
        guard phase != .running || runningSince != nil else {
            throw ConfigError.unreadable("Could not read the working-time clock.")
        }
        return Workday(
            day: day,
            accumulated: max(0, accumulated),
            runningSince: phase == .running ? runningSince : nil,
            phase: phase,
            limitLifted: limitLifted,
            dayFinished: dayFinished,
            pausedEntryId: phase == .paused ? pausedEntryId : nil,
            spans: spans(object["spans"], accumulated: accumulated, runningSince: phase == .running ? runningSince : nil)
        )
    }

    /// A file from an older version has no spans. Its start is still known while the clock was never paused.
    private static func spans(_ value: Any?, accumulated: TimeInterval, runningSince: Date?) -> [WorkSpan] {
        if let items = value as? [[String: String]] {
            return items.compactMap { item in
                guard let start = item["start"].flatMap({ iso.date(from: $0) }) else { return nil }
                return WorkSpan(start: start, end: item["end"].flatMap { iso.date(from: $0) })
            }
        }
        guard let runningSince, accumulated <= 0 else { return [] }
        return [WorkSpan(start: runningSince)]
    }

    private static func seconds(_ value: Any?) -> TimeInterval? {
        if let number = value as? Double { return number }
        if let number = value as? Int { return TimeInterval(number) }
        if let number = value as? NSNumber { return number.doubleValue }
        return nil
    }

    private static let iso: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}

enum WorkdayStore {
    static var fileURL: URL {
        FavoritesStore.fileURL
            .deletingLastPathComponent()
            .appendingPathComponent("workday.json")
    }

    static func load(now: Date = Date(), calendar: Calendar = .current) -> Workday? {
        guard let stored = read() else { return nil }
        let normalized = WorkdayMath.normalizing(stored, now: now, calendar: calendar)
        if normalized != stored {
            try? save(normalized)
        }
        return normalized
    }

    static func save(_ workday: Workday) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try WorkdayFile.data(for: workday).write(to: fileURL, options: .atomic)
    }

    static func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }

    private static func read() -> Workday? {
        guard let data = try? Data(contentsOf: fileURL), !data.isEmpty else { return nil }
        return try? WorkdayFile.workday(from: data)
    }
}
