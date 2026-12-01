import Foundation
import UserNotifications

/// Exactly two local notifications a day: when the bets open and when the night opens.
enum Notifier {
    private static let morningID = "prior.morning"
    private static let nightID = "prior.night"

    static func requestAndSchedule() async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        center.removePendingNotificationRequests(withIdentifiers: [morningID, nightID])
        await schedule(center, id: morningID, hour: 7, body: "Bugünün 5 bahsi hazır.")
        // Known gap: this also fires on days without bets.
        await schedule(center, id: nightID, hour: 22, body: "Bugün ne oldu? Kartların açılmayı bekliyor.")
    }

    private static func schedule(_ center: UNUserNotificationCenter, id: String, hour: Int, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = "PRIOR"
        content.body = body
        content.sound = .default

        var time = DateComponents()
        time.hour = hour
        time.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
