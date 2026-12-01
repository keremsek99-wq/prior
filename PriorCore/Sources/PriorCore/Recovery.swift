import Foundation

/// A day whose morning bets were placed but whose night was skipped can still be closed the next day.
public enum Recovery {
    /// How long an unsettled day stays recoverable. After that it is left unsettled and never scored.
    public static let maxAgeDays = 2

    /// The most recent earlier day that has all its bets but no results yet, or nil.
    public static func pending(in days: [DayRecord], todayKey: String, todayStart: Date) -> DayRecord? {
        let limit = TimeInterval(maxAgeDays) * 86_400 + 7_200
        return days
            .filter { day in
                day.dayKey < todayKey
                    && day.isComplete
                    && !day.isResolved
                    && todayStart.timeIntervalSince(day.dayStart) <= limit
            }
            .max { $0.dayKey < $1.dayKey }
    }
}
