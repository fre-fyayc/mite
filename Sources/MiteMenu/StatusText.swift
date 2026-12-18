import Foundation

/// The text in the menu bar, from plain values. Whole minutes as `h:mm`, so the width stays the same and nothing
/// changes every second. Seconds stay in the open menu.
enum StatusText {
    struct Result: Equatable {
        var text: String
        var overtime: Bool
    }

    /// `counted` is working time, `project` the running project timer, both in seconds.
    static func make(counted: TimeInterval?, project: TimeInterval?, standardMinutes: Int?) -> Result {
        var parts: [String] = []
        var overtime = false
        if let counted {
            var clock = hoursMinutes(counted)
            if WorkdayMath.isOvertime(elapsed: counted, standardMinutes: standardMinutes), let standardMinutes {
                overtime = true
                // The amount past the daily hours, so overtime does not rest on the red color alone.
                clock += " +" + hoursMinutes(counted - Double(standardMinutes * 60))
            }
            parts.append(clock)
        }
        if let project {
            parts.append(hoursMinutes(project))
        }
        return Result(text: parts.joined(separator: " · "), overtime: overtime)
    }

    /// `7:05` for 7 hours 5 minutes, `0:42` for 42 minutes. Partial minutes are left out.
    static func hoursMinutes(_ interval: TimeInterval) -> String {
        let minutes = max(0, Int(interval / 60))
        return String(format: "%d:%02d", minutes / 60, minutes % 60)
    }
}
