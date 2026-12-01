import Foundation

/// One bet in a Monday-start week can be doubled. The points formula is unchanged;
/// `Scoring.points` multiplies the result by two when the bet is marked.
public enum WeeklyDouble {
    /// ISO week key, Monday start: "2026-W15".
    public static func weekKey(for date: Date, calendar: Calendar) -> String {
        var calendar = calendar
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let parts = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return String(format: "%04d-W%02d", parts.yearForWeekOfYear ?? 0, parts.weekOfYear ?? 0)
    }

    /// True when this week does not already contain a doubled bet.
    public static func isAvailable(in days: [DayRecord], on dayStart: Date, calendar: Calendar) -> Bool {
        let week = weekKey(for: dayStart, calendar: calendar)
        return !days.contains { day in
            weekKey(for: day.dayStart, calendar: calendar) == week && day.bets.contains(where: \.doubled)
        }
    }
}
