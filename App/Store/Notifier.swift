import Foundation
import UserNotifications
import PriorCore

/// Two local notifications. 07:00 repeats every day once permission is granted.
/// 22:00 is a single fire for a day that still needs its night report, and is
/// removed again when that stops being true.
enum Notifier {
    private static let morningID = "prior.morning"
    private static let nightID = "prior.night"

    /// `requestPermission` prompts only the first time. Later calls only refresh the night reminder.
    static func sync(day: DayRecord?, now: Date, calendar: Calendar, requestPermission: Bool) async {
        let center = UNUserNotificationCenter.current()
        if requestPermission {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
            await scheduleMorning(center)
        } else {
            guard await isAuthorized(center) else { return }
        }
        await scheduleNight(center, day: day, now: now, calendar: calendar)
    }

    private static func isAuthorized(_ center: UNUserNotificationCenter) async -> Bool {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined, .denied:
            return false
        @unknown default:
            return false
        }
    }

    private static func scheduleMorning(_ center: UNUserNotificationCenter) async {
        center.removePendingNotificationRequests(withIdentifiers: [morningID])
        var time = DateComponents()
        time.hour = DayClock.morningOpenHour
        time.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: morningID, content: content("Bugünün 5 bahsi hazır."), trigger: trigger))
    }

    private static func scheduleNight(
        _ center: UNUserNotificationCenter,
        day: DayRecord?,
        now: Date,
        calendar: Calendar
    ) async {
        // Same identifier as the old repeating reminder, so replacing it stops days without bets.
        center.removePendingNotificationRequests(withIdentifiers: [nightID])
        guard let fire = Reminders.nightFireDate(for: day, now: now, calendar: calendar) else { return }

        var time = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        time.timeZone = nil
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
        try? await center.add(UNNotificationRequest(
            identifier: nightID,
            content: content("Bugün ne oldu? Kartların açılmayı bekliyor."),
            trigger: trigger
        ))
    }

    private static func content(_ body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "PRIOR"
        content.body = body
        content.sound = .default
        return content
    }
}
