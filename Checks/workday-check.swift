// swiftc -framework Security -o /tmp/workday-check Sources/MiteMenu/FavoritesStore.swift Sources/MiteMenu/MiteClient.swift Sources/MiteMenu/Keychain.swift Sources/MiteMenu/Workday.swift Sources/MiteMenu/WorkdayDifference.swift Sources/MiteMenu/WorkTimes.swift Sources/MiteMenu/PairList.swift Sources/MiteMenu/StatusText.swift Checks/workday-check.swift && /tmp/workday-check
import Foundation

private var failures: [String] = []

private func check(_ condition: Bool, _ message: String) {
    if !condition { failures.append(message) }
}

private func checkEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String) {
    if actual != expected {
        failures.append("\(message): \(actual) != \(expected)")
    }
}

private func checkClose(_ actual: TimeInterval, _ expected: TimeInterval, _ message: String) {
    if abs(actual - expected) > 0.001 {
        failures.append("\(message): \(actual) != \(expected)")
    }
}

private var calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    calendar.locale = Locale(identifier: "en_US_POSIX")
    return calendar
}()

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

private func pauseKeepsElapsedAndResumeContinues() {
    let start = date(2026, 11, 10, 8, 0)
    var clock = Workday.started(now: start, calendar: calendar)
    let pausedAt = start.addingTimeInterval(90)
    clock = clock.pausing(at: pausedAt)
    checkEqual(clock.phase, .paused, "pause phase")
    check(clock.runningSince == nil, "pause clears the start")
    checkClose(clock.elapsed(at: pausedAt.addingTimeInterval(500)), 90, "pause freezes elapsed")
    let resumed = pausedAt.addingTimeInterval(500)
    clock = clock.resuming(at: resumed)
    checkEqual(clock.phase, .running, "resume phase")
    checkClose(clock.elapsed(at: resumed.addingTimeInterval(30)), 120, "resume continues")
}

private func stopFinishesTheDayAndCannotResume() {
    let start = date(2026, 11, 10, 8, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    let stopped = clock.stopping(at: start.addingTimeInterval(3600))
    checkEqual(stopped.phase, .stopped, "stop phase")
    check(stopped.dayFinished, "stop finishes the day")
    checkClose(stopped.elapsed(at: start.addingTimeInterval(9000)), 3600, "stop freezes elapsed")
    let resumed = stopped.resuming(at: start.addingTimeInterval(9000))
    checkEqual(resumed, stopped, "a finished day does not resume")
    let loaded = try? WorkdayFile.workday(from: WorkdayFile.data(for: stopped))
    check(loaded?.dayFinished == true, "file keeps the finished day")
}

private func idleAndAClosedNightKeepCounting() {
    let start = date(2026, 11, 10, 12, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    let afterLunch = start.addingTimeInterval(90 * 60)
    let still = WorkdayMath.normalizing(clock, now: afterLunch, calendar: calendar)
    checkEqual(still, clock, "lunch leaves the clock running")
    checkClose(still.elapsed(at: afterLunch), 90 * 60, "lunch is counted")

    let evening = date(2026, 11, 10, 20, 0)
    let late = Workday.started(now: evening, calendar: calendar)
    let duringNight = date(2026, 11, 11, 4, 0)
    let acrossMidnight = WorkdayMath.normalizing(late, now: duringNight, calendar: calendar)
    checkEqual(acrossMidnight.phase, .running, "still running after midnight")
    checkEqual(acrossMidnight.day, "2026-11-10", "day stays the start day")
    checkClose(acrossMidnight.elapsed(at: duringNight), 8 * 3600, "closed hours count")
    checkEqual(WorkdayMath.dayPhrase(for: acrossMidnight.day, now: duringNight, calendar: calendar), "yesterday", "yesterday label")
    let nextMorning = date(2026, 11, 11, 9, 0)
    let capped = WorkdayMath.normalizing(late, now: nextMorning, calendar: calendar)
    checkEqual(capped.phase, .stopped, "a closed night stops at the limit")
    checkClose(capped.elapsed(at: nextMorning), WorkdayMath.maximumDuration, "asleep time after the limit is left out")
}

private func automaticStopLandsOnTenHoursFortyFiveMinutes() {
    let start = date(2026, 11, 10, 8, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    let justBefore = start.addingTimeInterval(WorkdayMath.maximumDuration - 1)
    checkEqual(WorkdayMath.normalizing(clock, now: justBefore, calendar: calendar).phase, .running, "one second before the limit")
    let morningAfter = start.addingTimeInterval(WorkdayMath.maximumDuration + 3 * 3600)
    let stopped = WorkdayMath.normalizing(clock, now: morningAfter, calendar: calendar)
    checkEqual(stopped.phase, .stopped, "automatic stop")
    checkEqual(stopped.day, "2026-11-10", "automatic stop keeps the day")
    checkClose(stopped.elapsed(at: morningAfter), WorkdayMath.maximumDuration, "time after the limit is left out")
    check(WorkdayMath.stoppedAtLimit(stopped), "recognized as the automatic stop")
    let manual = clock.stopping(at: start.addingTimeInterval(3600))
    check(!WorkdayMath.stoppedAtLimit(manual), "a manual stop is not the limit")
}

private func resumeAfterTheLimitKeepsCounting() {
    let start = date(2026, 11, 10, 8, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    let later = start.addingTimeInterval(WorkdayMath.maximumDuration + 600)
    let capped = WorkdayMath.normalizing(clock, now: later, calendar: calendar)
    let resumedAt = later.addingTimeInterval(60)
    let resumed = capped.resuming(at: resumedAt)
    checkEqual(resumed.phase, .running, "resume after the limit")
    check(resumed.limitLifted, "limit lifted")
    let after = resumedAt.addingTimeInterval(120)
    let kept = WorkdayMath.normalizing(resumed, now: after, calendar: calendar)
    checkEqual(kept.phase, .running, "does not stop again")
    checkClose(kept.elapsed(at: after), WorkdayMath.maximumDuration + 120, "counts past the limit")
    let loaded = try? WorkdayFile.workday(from: WorkdayFile.data(for: kept))
    check(loaded?.limitLifted == true, "file keeps the lifted limit")
}

private func pausedPreviousDayStaysFinished() {
    let start = date(2026, 11, 10, 8, 0)
    let clock = Workday.started(now: start, calendar: calendar).pausing(at: start.addingTimeInterval(8 * 3600))
    let morning = date(2026, 11, 11, 9, 0)
    let finished = WorkdayMath.normalizing(clock, now: morning, calendar: calendar)
    checkEqual(finished.phase, .stopped, "previous pause becomes stopped")
    checkClose(finished.elapsed(at: morning), 8 * 3600, "previous total")
}

private func sameDayIsLeftRunning() {
    let start = date(2026, 11, 10, 8, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    let later = start.addingTimeInterval(600)
    checkEqual(WorkdayMath.normalizing(clock, now: later, calendar: calendar), clock, "same day")
    check(WorkdayMath.dayPhrase(for: clock.day, now: later, calendar: calendar) == nil, "no day label today")
}

private func gapUsesWholeMinutes() {
    checkEqual(WorkdayMath.gapMinutes(elapsed: 14 * 60 + 59, bookedMinutes: 0), 14, "no round up")
    checkEqual(WorkdayMath.gapMinutes(elapsed: 61, bookedMinutes: 0), 1, "one minute")
    checkEqual(WorkdayMath.gapMinutes(elapsed: 59, bookedMinutes: 0), 0, "partial minute")
    checkEqual(WorkdayMath.gapMinutes(elapsed: 50 * 60, bookedMinutes: 45), 5, "difference")
    checkEqual(WorkdayMath.gapMinutes(elapsed: 30 * 60, bookedMinutes: 45), 0, "booked ahead")
}

private func lunchBreakIsLeftOutAfterSixHours() {
    let start = date(2026, 11, 10, 8, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    func counted(_ minutes: Double, lunch: Bool = true) -> TimeInterval {
        clock.counted(at: start.addingTimeInterval(minutes * 60), lunchBreak: lunch) / 60
    }
    checkClose(counted(359), 359, "before 6 hours nothing is deducted")
    checkClose(counted(360), 360, "at 6 hours nothing is deducted")
    checkClose(counted(375), 360, "counted time waits at 6 hours")
    checkClose(counted(390), 360, "the full break is deducted at 6:30")
    checkClose(counted(510), 480, "8:30 counts as 8 hours")
    checkClose(counted(510, lunch: false), 510, "switch off counts everything")
    let paused = clock.pausing(at: start.addingTimeInterval(4 * 3600)).resuming(at: start.addingTimeInterval(5 * 3600))
    checkClose(paused.counted(at: start.addingTimeInterval(9.5 * 3600), lunchBreak: true), 8 * 3600, "a manual pause does not replace the lunch break")
}

private func lunchBreakSetting() throws {
    let off = try JSONDecoder().decode(AppConfig.self, from: Data(#"{"account":"acme","pairs":[]}"#.utf8))
    check(!off.lunchBreak, "lunch break is off by default")
    let on = try JSONDecoder().decode(AppConfig.self, from: Data(#"{"account":"acme","pairs":[],"lunchBreak":true}"#.utf8))
    check(on.lunchBreak, "lunch break is read from the config")
}

private func overtimeStartsAtTheDailyTarget() {
    check(!WorkdayMath.isOvertime(elapsed: 8 * 3600 - 1, standardMinutes: 480), "before target")
    check(WorkdayMath.isOvertime(elapsed: 8 * 3600, standardMinutes: 480), "at target")
    check(!WorkdayMath.isOvertime(elapsed: 9 * 3600, standardMinutes: nil), "no target")
    check(!WorkdayMath.isOvertime(elapsed: 9 * 3600, standardMinutes: 0), "zero target")
}

private func bookedMinutesIncludeTheLiveRunOnce() {
    let now = date(2026, 11, 10, 10, 0)
    let entries = [
        TodayEntry(id: 1, minutes: 30, note: "ABC-1", headline: "Customer — Consulting", locked: false, projectId: 7, serviceId: 8),
        TodayEntry(id: 2, minutes: 15, note: "", headline: "Internal — Meetings", locked: false, projectId: 9, serviceId: 4),
    ]
    let tracker = TrackerSnapshot(entryId: 2, since: now.addingTimeInterval(-10 * 60), minutesAlready: 15, headline: "Internal — Meetings", note: "")
    checkEqual(WorkdayMath.bookedMinutes(entries: entries, tracker: tracker, now: now), 55, "live run once")
    checkEqual(WorkdayMath.bookedMinutes(entries: entries, tracker: nil, now: now), 45, "stored only")
}

private func bookedMinutesDoNotAddTimeAlreadyStored() {
    let now = date(2026, 11, 10, 10, 0)
    let entries = [TodayEntry(id: 2, minutes: 25, note: "", headline: "Internal — Meetings", locked: false)]
    let tracker = TrackerSnapshot(entryId: 2, since: now.addingTimeInterval(-10 * 60), minutesAlready: 15, headline: "Internal — Meetings", note: "")
    checkEqual(WorkdayMath.bookedMinutes(entries: entries, tracker: tracker, now: now), 25, "already stored")
}

private func differenceEntryMatchesTheWorkingTimeNote() {
    let entries = [
        TodayEntry(id: 1, minutes: 20, note: "ticket", headline: "Internal", locked: false, projectId: 9, serviceId: 4),
        TodayEntry(id: 2, minutes: 12, note: "Working time", headline: "Internal", locked: true, projectId: 9, serviceId: 4),
        TodayEntry(id: 3, minutes: 8, note: "Working time", headline: "Internal", locked: false, projectId: 9, serviceId: 4),
    ]
    checkEqual(WorkdayMath.differenceEntry(in: entries, projectId: 9, serviceId: 4, runningId: nil)?.id, 3, "unlocked note")
    check(WorkdayMath.differenceEntry(in: entries, projectId: 9, serviceId: 4, runningId: 3) == nil, "skip the running entry")
}

private func parseHours() {
    checkEqual(WorkdayMath.parseHours("8"), 480, "8")
    checkEqual(WorkdayMath.parseHours("8h"), 480, "8h")
    checkEqual(WorkdayMath.parseHours("7.5"), 450, "7.5")
    checkEqual(WorkdayMath.parseHours("7,5"), 450, "7,5")
    checkEqual(WorkdayMath.parseHours("7:30"), 450, "7:30")
    checkEqual(WorkdayMath.parseHours("08:05"), 485, "08:05")
    check(WorkdayMath.parseHours("") == nil, "empty")
    check(WorkdayMath.parseHours("0") == nil, "zero")
    check(WorkdayMath.parseHours("24:01") == nil, "over a day")
    check(WorkdayMath.parseHours("7:60") == nil, "bad minutes")
    checkEqual(WorkdayMath.formatHoursField(480), "8", "field hours")
    checkEqual(WorkdayMath.formatHoursField(450), "7:30", "field minutes")
    checkEqual(WorkdayMath.formatTarget(480), "8:00", "target")
}

private func pausedProjectIsKeptUntilResume() throws {
    let start = date(2026, 11, 20, 8, 0)
    var paused = Workday.started(now: start, calendar: calendar).pausing(at: start.addingTimeInterval(3600))
    paused.pausedEntryId = 42
    let loaded = try WorkdayFile.workday(from: WorkdayFile.data(for: paused))
    checkEqual(loaded.pausedEntryId, 42, "paused project survives the clock file")
    checkEqual(loaded.resuming(at: start.addingTimeInterval(5400)).pausedEntryId, nil, "resume hands the paused project back once")
    checkEqual(loaded.stopping(at: start.addingTimeInterval(5400)).pausedEntryId, nil, "stop forgets the paused project")
}

private func stopRoundsTheProjectTimer() {
    let now = date(2026, 11, 20, 12, 0)
    let entries = [
        TodayEntry(id: 1, minutes: 30, note: "", headline: "", locked: false),
        TodayEntry(id: 2, minutes: 10, note: "", headline: "", locked: false),
    ]
    let running = TrackerSnapshot(entryId: 2, since: now.addingTimeInterval(-7 * 60), minutesAlready: 10, headline: "", note: "")
    checkEqual(WorkdayMath.bookedMinutesAfterFinish(entries: entries, tracker: running, pausedEntryId: nil, increment: 15, now: now), 60, "running timer rounds 17 min up to the next 15-min block")
    checkEqual(WorkdayMath.bookedMinutesAfterFinish(entries: entries, tracker: running, pausedEntryId: nil, increment: nil, now: now), 47, "no rounding keeps live minutes")
    checkEqual(WorkdayMath.bookedMinutesAfterFinish(entries: entries, tracker: nil, pausedEntryId: 2, increment: 15, now: now), 45, "paused project rounds up on stop")
    checkEqual(WorkdayMath.bookedMinutesAfterFinish(entries: entries, tracker: nil, pausedEntryId: nil, increment: 15, now: now), 40, "nothing to finish leaves minutes")
}

private func clockFileRoundTrip() throws {
    let start = date(2026, 11, 10, 8, 15)
    let clock = Workday.started(now: start, calendar: calendar)
    let loaded = try WorkdayFile.workday(from: WorkdayFile.data(for: clock))
    checkEqual(loaded.day, "2026-11-10", "file day")
    checkEqual(loaded.phase, .running, "file phase")
    checkClose(loaded.accumulated, 0, "file accumulated")
    checkClose(loaded.runningSince?.timeIntervalSince(start) ?? 99, 0, "file start")
}

private func configKeepsWorkingTimeKeys() throws {
    let original = """
    {
      "account": "acme",
      "differenceProjectId": 1002,
      "differenceServiceId": 12,
      "pairs": [
        { "label": "Internal — Administration", "projectId": 1002, "serviceId": 12 }
      ],
      "standardMinutes": 480,
      "timesProjectId": 1002,
      "timesServiceId": 12
    }
    """
    let config = try JSONDecoder().decode(AppConfig.self, from: Data(original.utf8))
    checkEqual(config.standardMinutes, 480, "standard minutes")
    checkEqual(config.differencePair?.label, "Internal — Administration", "difference pair")
    checkEqual(config.timesPair?.label, "Internal — Administration", "times pair")
    let cleared = try JSONDecoder().decode(AppConfig.self, from: Data(#"{"account":"acme","pairs":[]}"#.utf8))
    check(cleared.standardMinutes == nil, "cleared hours")
    check(cleared.differencePair == nil, "cleared pair")
}

private func timesNote() throws {
    let start = date(2026, 11, 18, 8, 12)
    func note(_ clock: Workday) -> String? { WorkTimes.note(for: clock, calendar: calendar) }
    let running = Workday.started(now: start, calendar: calendar)
    checkEqual(note(running), "08:12–", "times while running")
    let paused = running.pausing(at: date(2026, 11, 18, 12, 5))
    checkEqual(note(paused), "08:12–, Pause 12:05–", "times while paused")
    let resumed = paused.resuming(at: date(2026, 11, 18, 12, 40))
    checkEqual(note(resumed), "08:12–, Pause 12:05–12:40", "times after a break")
    let stopped = resumed.stopping(at: date(2026, 11, 18, 17, 3))
    checkEqual(note(stopped), "08:12–17:03, Pause 12:05–12:40", "times once stopped")
    checkEqual(note(resumed.pausing(at: date(2026, 11, 18, 17, 3)).stopping(at: date(2026, 11, 18, 18, 0))), "08:12–17:03, Pause 12:05–12:40", "stop while paused ends at the pause")
    let blink = running.pausing(at: start.addingTimeInterval(61)).resuming(at: start.addingTimeInterval(80))
    checkEqual(note(blink), "08:12–", "a break within one minute is left out")
    checkEqual(note(resumed.stoppingAtLimit()), "08:12–19:32, Pause 12:05–12:40", "the automatic stop ends after 10:45 of work")
    let overnight = WorkdayMath.normalizing(paused, now: date(2026, 11, 19, 8, 0), calendar: calendar)
    checkEqual(note(overnight), "08:12–12:05", "a day left paused ends at the pause")

    let loaded = try WorkdayFile.workday(from: WorkdayFile.data(for: resumed))
    checkEqual(loaded.spans, resumed.spans, "file keeps the spans")
    let oldRunning = #"{"accumulated":0,"day":"2026-11-18","phase":"running","runningSince":"2026-11-18T08:12:00Z"}"#
    checkEqual(note(try WorkdayFile.workday(from: Data(oldRunning.utf8))), "08:12–", "an old file that never paused knows its start")
    let oldPaused = try WorkdayFile.workday(from: Data(#"{"accumulated":60,"day":"2026-11-18","phase":"paused"}"#.utf8))
    check(note(oldPaused.resuming(at: start)) == nil, "an old paused file never invents a start")
}

private func timesLogKeepsUnsentDays() throws {
    let now = date(2026, 11, 18, 17, 3)
    let stopped = Workday.started(now: date(2026, 11, 18, 8, 12), calendar: calendar).stopping(at: now)
    var log = TimesLog()
    log.record(stopped, now: now, calendar: calendar)
    checkEqual(log.unsent.map(\.note), ["08:12–17:03"], "a new day is unsent")
    log.markSent(day: "2026-11-18", entryId: 60, note: "08:12–")
    checkEqual(log.unsent.count, 1, "an older note does not count as sent")
    log.markSent(day: "2026-11-18", entryId: 60, note: "08:12–17:03")
    check(log.unsent.isEmpty, "the sent day is done")
    checkEqual(log.entryIds, [60], "the entry is known")
    checkEqual(try TimesLogStore.decode(TimesLogStore.encode(log)), log, "times file round trip")

    let again = date(2026, 11, 18, 18, 0)
    let restarted = Workday.started(now: again, earlier: log.finishedSpans(on: "2026-11-18", before: again), calendar: calendar)
    checkClose(restarted.elapsed(at: again), 0, "earlier times do not count as working time again")
    log.record(restarted, now: again, calendar: calendar)
    checkEqual(log.unsent.map(\.note), ["08:12–, Pause 17:03–18:00"], "a restarted day keeps its start")
    checkEqual(log.unsent.first?.entryId, 60, "a restarted day keeps its entry")

    var late = TimesLog()
    late.record(stopped, now: date(2026, 11, 19, 8, 0), calendar: calendar)
    check(late.days.isEmpty, "an earlier day is not recorded afterwards")
    log.record(stopped, now: date(2026, 12, 18, 8, 0), calendar: calendar)
    check(log.days.isEmpty, "old days are dropped")
}

private func timesCalls() async {
    var day = TimesLog.Day(day: "2026-11-18", spans: [], note: "08:12–")
    func run(_ name: String, _ answers: [String: (Int, String)], id: Int, calls: [String]) async -> ScriptedTransport {
        let transport = ScriptedTransport(answers)
        do {
            let saved = try await client(transport).saveTimes(day, projectId: 103, serviceId: 12)
            checkEqual(saved, id, "\(name): entry")
        } catch {
            failures.append("\(name) failed: \(error)")
        }
        checkEqual(transport.calls, calls, "\(name): calls")
        return transport
    }
    let list = "GET /time_entries.json?user_id=current&at=2026-11-18"
    let created = await run("first times", [list: (200, "[]"), "POST /time_entries.json": (201, #"{"time_entry":{"id":60,"minutes":0}}"#)],
                            id: 60, calls: [list, "POST /time_entries.json"])
    let entry = created.sent.last?.body?["time_entry"] as? [String: Any]
    checkEqual(entry?["minutes"] as? Int, 0, "times have no minutes")
    checkEqual(entry?["note"] as? String, "08:12–", "times note")
    checkEqual(entry?["date_at"] as? String, "2026-11-18", "times day")

    let lost = #"[{"time_entry":{"id":61,"minutes":0,"note":"08:12–","project_id":103,"service_id":12}}]"#
    _ = await run("lost answer", [list: (200, lost)], id: 61, calls: [list])

    day.entryId = 60
    day.note = "08:12–17:03"
    let updated = await run("later times", ["PATCH /time_entries/60.json": (200, "{}")], id: 60, calls: ["PATCH /time_entries/60.json"])
    let change = updated.sent.last?.body?["time_entry"] as? [String: Any]
    checkEqual(change?.keys.sorted(), ["note"], "an update changes only the note")

    _ = await run("deleted entry", [list: (200, "[]"), "PATCH /time_entries/60.json": (404, "{}"), "POST /time_entries.json": (201, #"{"time_entry":{"id":62,"minutes":0}}"#)],
                  id: 62, calls: ["PATCH /time_entries/60.json", list, "POST /time_entries.json"])
}

private func morningReminder() {
    // 2026-11-18 is a Wednesday, 2026-11-21 a Saturday.
    let wednesday = date(2026, 11, 18, 8, 10)
    let saturday = date(2026, 11, 21, 9, 0)
    check(WorkdayMath.shouldRemindToStart(workday: nil, now: wednesday, handledDay: nil, enabled: true, calendar: calendar), "weekday with no clock reminds")
    check(!WorkdayMath.shouldRemindToStart(workday: nil, now: saturday, handledDay: nil, enabled: true, calendar: calendar), "weekend does not remind")
    check(!WorkdayMath.shouldRemindToStart(workday: nil, now: wednesday, handledDay: "2026-11-18", enabled: true, calendar: calendar), "handled today does not remind")
    check(WorkdayMath.shouldRemindToStart(workday: nil, now: wednesday, handledDay: "2026-11-17", enabled: true, calendar: calendar), "handled yesterday reminds")
    check(!WorkdayMath.shouldRemindToStart(workday: nil, now: wednesday, handledDay: nil, enabled: false, calendar: calendar), "reminder off does not remind")
    let runningToday = Workday.started(now: date(2026, 11, 18, 7, 30), calendar: calendar)
    check(!WorkdayMath.shouldRemindToStart(workday: runningToday, now: wednesday, handledDay: nil, enabled: true, calendar: calendar), "running clock does not remind")
    let pausedToday = runningToday.pausing(at: date(2026, 11, 18, 7, 45))
    check(!WorkdayMath.shouldRemindToStart(workday: pausedToday, now: wednesday, handledDay: nil, enabled: true, calendar: calendar), "paused clock today does not remind")
    let stoppedYesterday = Workday.started(now: date(2026, 11, 17, 8, 0), calendar: calendar).stopping(at: date(2026, 11, 17, 17, 0))
    check(WorkdayMath.shouldRemindToStart(workday: stoppedYesterday, now: wednesday, handledDay: nil, enabled: true, calendar: calendar), "stopped clock from yesterday reminds")
}

private func dayEntriesBelongToOneDay() {
    var list = DayEntries()
    check(!list.isLoaded(for: "2026-11-18"), "empty list is not loaded")
    let entry = TodayEntry(id: 1, minutes: 30, note: "", headline: "A", locked: false)
    list.error = "failed"
    list.apply([entry], day: "2026-11-18")
    check(list.isLoaded(for: "2026-11-18"), "applied list is loaded for its day")
    check(!list.isLoaded(for: "2026-11-19"), "applied list is not loaded for the next day")
    check(list.error == nil, "apply clears the error")
    checkEqual(list.entries, [entry], "apply keeps the entries")
}

private func differenceUsesTheClocksDay() {
    let start = date(2026, 11, 18, 8, 0)
    let now = date(2026, 11, 18, 10, 0)
    let clock = Workday.started(now: start, calendar: calendar)
    let booked = TodayEntry(id: 1, minutes: 60, note: "", headline: "A", locked: false)
    let running = TrackerSnapshot(entryId: 2, since: date(2026, 11, 18, 9, 53), minutesAlready: 0, headline: "B", note: "")

    var notLoaded = WorkdayDifference(workday: clock, today: DayEntries(), past: DayEntries(), tracker: running, now: now, calendar: calendar)
    check(!notLoaded.isLoaded, "today's difference waits for today's entries")
    checkEqual(notLoaded.entries, [], "no entries before loading")
    notLoaded.today.error = "failed"
    checkEqual(notLoaded.error, "failed", "today's error is shown for today's clock")

    var today = DayEntries()
    today.apply([booked], day: "2026-11-18")
    let loaded = WorkdayDifference(workday: clock, today: today, past: DayEntries(), tracker: running, now: now, calendar: calendar)
    check(loaded.isLoaded, "today's difference is loaded")
    checkEqual(loaded.gapMinutes(lunchBreak: false), 120 - 60 - 7, "gap counts the running timer")
    checkEqual(loaded.gapMinutes(lunchBreak: false, afterFinish: true, increment: 15), 120 - 60 - 15, "gap after finish rounds the running timer")
    checkEqual(loaded.gapMinutes(lunchBreak: false, afterFinish: true, increment: nil), 120 - 60 - 7, "gap after finish without rounding")

    let nextDay = date(2026, 11, 19, 9, 0)
    let stopped = clock.stopping(at: now)
    let stale = WorkdayDifference(workday: stopped, today: today, past: DayEntries(), tracker: running, now: nextDay, calendar: calendar)
    check(!stale.isToday, "yesterday's clock is not today")
    check(!stale.isLoaded, "yesterday's difference waits for that day's entries")
    check(stale.liveTracker == nil, "today's timer does not count for yesterday")
    var past = DayEntries(day: "2026-11-18")
    past.apply([booked], day: "2026-11-18")
    let pastLoaded = WorkdayDifference(workday: stopped, today: DayEntries(), past: past, tracker: running, now: nextDay, calendar: calendar)
    check(pastLoaded.isLoaded, "yesterday's entries are loaded")
    checkEqual(pastLoaded.gapMinutes(lunchBreak: false, afterFinish: true, increment: 15), 120 - 60, "yesterday's gap ignores today's timer")

    let long = WorkdayDifference(workday: clock, today: DayEntries(), past: DayEntries(), tracker: nil, now: date(2026, 11, 18, 15, 0), calendar: calendar)
    checkEqual(long.gapMinutes(lunchBreak: true), 7 * 60 - 30, "gap leaves lunch out")
}

private func pairListEdits() {
    let a = FavoritePair(label: "A", projectId: 1, serviceId: 1)
    let b = FavoritePair(label: "B", projectId: 2, serviceId: 1)
    let c = FavoritePair(label: "C", projectId: 3, serviceId: 1)
    let d = FavoritePair(label: "D", projectId: 4, serviceId: 1)
    let list = [a, b, c, d]

    let down = PairList.moving(list, rows: [0], to: 2)
    checkEqual(down.pairs.map(\.label), ["B", "A", "C", "D"], "move A below B")
    checkEqual(down.rows, IndexSet([1]), "moved row stays selected")
    let up = PairList.moving(list, rows: [3], to: 0)
    checkEqual(up.pairs.map(\.label), ["D", "A", "B", "C"], "move D to the top")
    let block = PairList.moving(list, rows: [0, 2], to: 4)
    checkEqual(block.pairs.map(\.label), ["B", "D", "A", "C"], "move two rows to the end")
    checkEqual(block.rows, IndexSet([2, 3]), "moved rows stay selected")
    checkEqual(PairList.moving(list, rows: [1], to: 1).pairs, list, "drop in place changes nothing")
    checkEqual(PairList.moving(list, rows: [9], to: 0).pairs, list, "a missing row changes nothing")

    checkEqual(PairList.removing(list, rows: [1, 3]).map(\.label), ["A", "C"], "remove two rows")
    checkEqual(PairList.renaming(list, row: 1, to: "  Bee  ")[1].label, "Bee", "rename trims")
    checkEqual(PairList.renaming(list, row: 1, to: "   "), list, "blank name keeps the old one")
    check(PairList.nameIsShared(PairList.renaming(list, row: 1, to: "A"), row: 1), "shared name is found")
    check(!PairList.nameIsShared(list, row: 1), "unique name is not shared")
}

private func statusTextIsCalm() {
    checkEqual(StatusText.hoursMinutes(42 * 60 + 59), "0:42", "partial minutes are left out")
    checkEqual(StatusText.hoursMinutes(7 * 3600 + 5 * 60), "7:05", "hours and minutes")
    checkEqual(StatusText.make(counted: nil, project: nil, standardMinutes: 480), .init(text: "", overtime: false), "nothing running")
    checkEqual(StatusText.make(counted: 3 * 3600, project: 25 * 60, standardMinutes: 480).text, "3:00 · 0:25", "both clocks")
    let over = StatusText.make(counted: 8 * 3600 + 12 * 60, project: nil, standardMinutes: 480)
    checkEqual(over, .init(text: "8:12 +0:12", overtime: true), "overtime shows the amount past the target")
    checkEqual(StatusText.make(counted: 9 * 3600, project: nil, standardMinutes: nil).overtime, false, "no target, no overtime")
}

/// Replays mite answers by "METHOD path" and records every request, so client calls run without the network.
private final class ScriptedTransport: MiteTransport, @unchecked Sendable {
    struct Sent {
        let method: String
        let path: String
        let body: [String: Any]?
    }

    private let lock = NSLock()
    private var answers: [String: (Int, String)]
    private var sentRequests: [Sent] = []

    init(_ answers: [String: (Int, String)]) {
        self.answers = answers
    }

    var sent: [Sent] { lock.withLock { sentRequests } }
    var calls: [String] { sent.map { "\($0.method) \($0.path)" } }

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        let url = request.url!
        let path = url.path + (url.query.map { "?" + $0 } ?? "")
        let key = "\(request.httpMethod ?? "GET") \(path)"
        let body = request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let answer: (Int, String) = lock.withLock {
            sentRequests.append(Sent(method: request.httpMethod ?? "GET", path: path, body: body))
            return answers[key] ?? (404, #"{"error":"not scripted: \#(key)"}"#)
        }
        let response = HTTPURLResponse(url: url, statusCode: answer.0, httpVersion: nil, headerFields: nil)!
        return (Data(answer.1.utf8), response)
    }
}

private func client(_ transport: ScriptedTransport) -> MiteClient {
    MiteClient(account: "demo", apiKey: "key", transport: transport)
}

private func clientCalls() async {
    // Start creates the entry, then starts its tracker.
    let start = ScriptedTransport([
        "POST /time_entries.json": (201, #"{"time_entry":{"id":42,"minutes":0}}"#),
        "PATCH /tracker/42.json": (200, #"{"tracker":{"tracking_time_entry":{"id":42,"minutes":0,"since":"2026-11-18T08:00:00Z"}}}"#),
    ])
    do {
        let snapshot = try await client(start).start(projectId: 101, serviceId: 11, note: "TICKET-1", headline: "Acme — Development")
        checkEqual(snapshot.entryId, 42, "start returns the new entry")
        checkEqual(snapshot.headline, "Acme — Development", "start keeps the headline")
        checkEqual(start.calls, ["POST /time_entries.json", "PATCH /tracker/42.json"], "start calls")
        let entry = start.sent.first?.body?["time_entry"] as? [String: Any]
        checkEqual(entry?["project_id"] as? Int, 101, "start sends the project")
        checkEqual(entry?["service_id"] as? Int, 11, "start sends the service")
        checkEqual(entry?["note"] as? String, "TICKET-1", "start sends the note")
    } catch {
        failures.append("start failed: \(error)")
    }

    // A tracker that cannot start leaves no empty entry behind.
    let failedStart = ScriptedTransport([
        "POST /time_entries.json": (201, #"{"time_entry":{"id":43,"minutes":0}}"#),
        "PATCH /tracker/43.json": (500, #"{"error":"busy"}"#),
        "DELETE /time_entries/43.json": (200, "{}"),
    ])
    do {
        _ = try await client(failedStart).start(projectId: 101, serviceId: 11, note: "", headline: "")
        failures.append("a failed tracker start should throw")
    } catch {
        checkEqual(failedStart.calls.last, "DELETE /time_entries/43.json", "a failed start deletes the new entry")
    }

    // Finish rounds the whole entry up to the next block.
    let finish = ScriptedTransport([
        "DELETE /tracker/7.json": (200, #"{"tracker":{"stopped_time_entry":{"id":7,"minutes":17}}}"#),
        "PATCH /time_entries/7.json": (200, "{}"),
    ])
    do {
        let since = Date().addingTimeInterval(-5 * 60)
        try await client(finish).finish(entryId: 7, minutesAlready: 12, since: since, roundUpTo: 15)
        checkEqual(finish.calls, ["DELETE /tracker/7.json", "PATCH /time_entries/7.json"], "finish calls")
        let minutes = (finish.sent.last?.body?["time_entry"] as? [String: Any])?["minutes"] as? Int
        checkEqual(minutes, 30, "finish saves 17 minutes as 30")
    } catch {
        failures.append("finish failed: \(error)")
    }

    // Without rounding, finish is a pause: the tracker stops and nothing is rewritten.
    let pause = ScriptedTransport(["DELETE /tracker/7.json": (200, #"{"tracker":{"stopped_time_entry":{"id":7,"minutes":17}}}"#)])
    do {
        try await client(pause).finish(entryId: 7, minutesAlready: 12, since: Date(), roundUpTo: 0)
        checkEqual(pause.calls, ["DELETE /tracker/7.json"], "finish without rounding only stops")
    } catch {
        failures.append("pause failed: \(error)")
    }

    // Adding the difference writes exact minutes on the chosen day, with the Working time note.
    let difference = ScriptedTransport(["POST /time_entries.json": (201, #"{"time_entry":{"id":50,"minutes":37}}"#)])
    do {
        try await client(difference).addSettledTime(projectId: 103, serviceId: 12, minutes: 37, note: WorkdayMath.differenceNote, day: "2026-11-17")
        let entry = difference.sent.first?.body?["time_entry"] as? [String: Any]
        checkEqual(entry?["minutes"] as? Int, 37, "difference minutes are exact")
        checkEqual(entry?["date_at"] as? String, "2026-11-17", "difference goes on the clock's day")
        checkEqual(entry?["note"] as? String, "Working time", "difference note")
    } catch {
        failures.append("difference failed: \(error)")
    }

    // A rejected key surfaces mite's status.
    let denied = ScriptedTransport(["GET /daily.json": (401, #"{"error":"Access denied"}"#)])
    do {
        _ = try await client(denied).today()
        failures.append("a 401 should throw")
    } catch MiteError.requestFailed(let status, _) {
        checkEqual(status, 401, "a rejected key reports 401")
    } catch {
        failures.append("unexpected error: \(error)")
    }
}

/// Runs the async checks from the synchronous entry point.
private func runAsync(_ body: @escaping () async -> Void) {
    let done = DispatchSemaphore(value: 0)
    Task {
        await body()
        done.signal()
    }
    done.wait()
}

@main
struct WorkdayCheck {
    static func main() {
        pauseKeepsElapsedAndResumeContinues()
        stopFinishesTheDayAndCannotResume()
        idleAndAClosedNightKeepCounting()
        automaticStopLandsOnTenHoursFortyFiveMinutes()
        resumeAfterTheLimitKeepsCounting()
        pausedPreviousDayStaysFinished()
        sameDayIsLeftRunning()
        gapUsesWholeMinutes()
        overtimeStartsAtTheDailyTarget()
        lunchBreakIsLeftOutAfterSixHours()
        bookedMinutesIncludeTheLiveRunOnce()
        bookedMinutesDoNotAddTimeAlreadyStored()
        differenceEntryMatchesTheWorkingTimeNote()
        parseHours()
        stopRoundsTheProjectTimer()
        morningReminder()
        dayEntriesBelongToOneDay()
        differenceUsesTheClocksDay()
        pairListEdits()
        statusTextIsCalm()
        runAsync(clientCalls)
        runAsync(timesCalls)
        do {
            try clockFileRoundTrip()
            try pausedProjectIsKeptUntilResume()
            try configKeepsWorkingTimeKeys()
            try lunchBreakSetting()
            try timesNote()
            try timesLogKeepsUnsentDays()
        } catch {
            failures.append(error.localizedDescription)
        }

        if failures.isEmpty {
            print("ok")
        } else {
            for failure in failures {
                print(failure)
            }
            exit(1)
        }
    }
}
