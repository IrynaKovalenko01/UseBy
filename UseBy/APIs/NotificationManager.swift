import UserNotifications
import Foundation

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    // Called once at app launch -- asks the user for permission to send notifications.
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, error in
            if let error {
                print("Notification permission error: \(error)")
            }
        }
    }

    // Schedules up to 3 notifications for a pantry item:
    //   - 7 days before expiry: "expiring soon"
    //   - 2 days before expiry: "expiring urgently"
    //   - Day of expiry: "expiring today"
    // Cancels any existing notifications for the item first so edits don't stack up.
    func schedule(for item: PantryItem) {
        cancel(for: item)

        let name = item.name
        let id = item.notificationID

        if let date = notificationDate(daysBeforeExpiry: 7, expiry: item.expiryDate) {
            addNotification(
                id: "\(id)-soon",
                title: "\(name) is expiring soon",
                body: "You have 7 days left. Plan a meal or use it up.",
                at: date
            )
        }

        if let date = notificationDate(daysBeforeExpiry: 2, expiry: item.expiryDate) {
            addNotification(
                id: "\(id)-urgent",
                title: "\(name) expires in 2 days",
                body: "Use it now before it goes to waste.",
                at: date
            )
        }

        if let date = notificationDate(daysBeforeExpiry: 0, expiry: item.expiryDate) {
            addNotification(
                id: "\(id)-expiring",
                title: "\(name) expires today",
                body: "Last chance -- use it today.",
                at: date
            )
        }
    }

    // Removes all pending notifications for a pantry item.
    // Call this before deleting or discarding an item.
    func cancel(for item: PantryItem) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [
                "\(item.notificationID)-soon",
                "\(item.notificationID)-urgent",
                "\(item.notificationID)-expiring"
            ]
        )
    }

    // Returns 9am on the day that is `days` before expiry.
    // Returns nil if that date is in the past.
    private func notificationDate(daysBeforeExpiry days: Int, expiry: Date) -> Date? {
        let calendar = Calendar.current
        guard let fireDay = calendar.date(byAdding: .day, value: -days, to: expiry) else {
            return nil
        }
        var components = calendar.dateComponents([.year, .month, .day], from: fireDay)
        components.hour = 9
        components.minute = 0
        components.second = 0
        guard let fireDate = calendar.date(from: components) else { return nil }
        return fireDate > Date() ? fireDate : nil
    }

    // Builds and queues one local notification.
    private func addNotification(id: String, title: String, body: String, at date: Date) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: date
        )
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: components,
            repeats: false
        )

        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                print("Failed to schedule notification \(id): \(error)")
            }
        }
    }
}
