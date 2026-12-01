import Foundation

/// When the daily reminders are due. The 07:00 reminder is a repeating local
/// notification and is not decided here. 22:00 is per day: it exists only while
/// that day still has a night report to give, and only until that moment.
public enum Reminders {
    /// The instant the 22:00 reminder should fire for `day`, or nil when it should not be scheduled.
    public static func nightFireDate(for day: DayRecord?, now: Date, calendar: Calendar) -> Date? {
        guard let day, day.isComplete, day.nextUnreported != nil else { return nil }
        var parts = calendar.dateComponents([.year, .month, .day], from: day.dayStart)
        parts.hour = DayClock.nightOpenHour
        parts.minute = 0
        parts.second = 0
        guard let fire = calendar.date(from: parts), fire > now else { return nil }
        return fire
    }
}
