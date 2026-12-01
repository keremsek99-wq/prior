import Foundation

public enum AppWindow: String, Sendable {
    case morning
    case locked
    case night
}

/// The app has two windows a day. Everything about "what time is it for the app" lives here.
public enum DayClock {
    public static let morningOpenHour = 7
    public static let bettingCloseHour = 12
    public static let nightOpenHour = 22

    public static func window(hour: Int, betsComplete: Bool) -> AppWindow {
        if hour >= nightOpenHour || hour < morningOpenHour { return .night }
        if hour < bettingCloseHour && !betsComplete { return .morning }
        return .locked
    }

    public static func window(at date: Date, calendar: Calendar, betsComplete: Bool) -> AppWindow {
        window(hour: calendar.component(.hour, from: date), betsComplete: betsComplete)
    }

    /// Light theme 07:00–21:59, dark theme otherwise. Follows the clock, not the system setting.
    public static func isDaytime(hour: Int) -> Bool {
        hour >= morningOpenHour && hour < nightOpenHour
    }

    /// 00:00–06:59 still belongs to the previous day: that is when last night's results are read.
    public static func dayStart(for date: Date, calendar: Calendar) -> Date {
        let hour = calendar.component(.hour, from: date)
        let start = calendar.startOfDay(for: date)
        if hour < morningOpenHour {
            return calendar.date(byAdding: .day, value: -1, to: start) ?? start
        }
        return start
    }

    public static func dayKey(for date: Date, calendar: Calendar) -> String {
        let start = dayStart(for: date, calendar: calendar)
        let parts = calendar.dateComponents([.year, .month, .day], from: start)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// The next time the window changes: 07:00, 12:00 or 22:00.
    public static func nextWindowChange(after date: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        var marks: [Date] = []
        for hour in [morningOpenHour, bettingCloseHour, nightOpenHour] {
            if let mark = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: start) {
                marks.append(mark)
            }
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: start),
           let morning = calendar.date(bySettingHour: morningOpenHour, minute: 0, second: 0, of: tomorrow) {
            marks.append(morning)
        }
        return marks.first { $0 > date } ?? date.addingTimeInterval(3600)
    }

    /// Seconds until tonight's reveal; 0 once the night window is open.
    public static func secondsUntilNight(from date: Date, calendar: Calendar) -> Int {
        let hour = calendar.component(.hour, from: date)
        if hour >= nightOpenHour || hour < morningOpenHour { return 0 }
        guard let target = calendar.date(bySettingHour: nightOpenHour, minute: 0, second: 0, of: date) else { return 0 }
        return max(0, Int(target.timeIntervalSince(date)))
    }

    /// 22449 -> "06:14:09"
    public static func clockString(seconds: Int) -> String {
        String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }
}
