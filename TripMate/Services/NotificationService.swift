import Foundation
import UserNotifications

/// Trip reminders are optional and only scheduled when the user enables them in Settings.
final class NotificationService {
    static let shared = NotificationService()

    func requestAuthorizationIfNeeded() async {
        guard UserDefaults.standard.bool(forKey: PreferenceKey.notifications) else { return }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func scheduleTripReminder(title: String, startDate: Date) async {
        guard UserDefaults.standard.bool(forKey: PreferenceKey.notifications),
              UserDefaults.standard.bool(forKey: PreferenceKey.tripReminders) else { return }
        await requestAuthorizationIfNeeded()

        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }

        let triggerDate = Calendar.current.date(byAdding: .day, value: -1, to: startDate) ?? startDate
        guard triggerDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = L10n["notification.trip.title"]
        content.body = String(format: L10n["notification.trip.body"], title)
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: "trip-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }
}
