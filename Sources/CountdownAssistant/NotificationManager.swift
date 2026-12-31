import Foundation
import UserNotifications
import CountdownCore

/// Schedules local notifications with the system notification center.
final class NotificationManager: NSObject, CountdownNotificationScheduling, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    /// Asks for notification permission the first time a reminder is needed.
    /// Returns `true` when notifications are allowed, `false` when denied or unavailable.
    func requestAuthorizationIfNeeded() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    /// Replaces every pending countdown reminder with the current plan.
    func reschedule(events: [CountdownEvent], now: Date) {
        let plans = NotificationPlanner.plan(events: events, now: now)
        center.removeAllPendingNotificationRequests()
        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default
            content.threadIdentifier = "countdown"

            var components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: plan.fireDate
            )
            // Pin the time zone so the reminder fires at the intended instant even if
            // the user travels to another time zone after scheduling it.
            components.timeZone = TimeZone.current
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: plan.identifier, content: content, trigger: trigger)
            center.add(request) { error in
                if let error {
                    NSLog("CountdownAssistant: failed to schedule notification %@: %@", plan.identifier, error.localizedDescription)
                }
            }
        }
    }

    /// Called once at launch: restore permission if needed, then resync reminders.
    func prepare(events: [CountdownEvent], now: Date = Date()) {
        let needsAuthorization = events.contains { !$0.reminderOffsets.isEmpty }
        Task { [weak self] in
            guard let self else { return }
            if needsAuthorization {
                _ = await self.requestAuthorizationIfNeeded()
            }
            self.reschedule(events: events, now: now)
        }
    }

    // Show banners and play a sound while the popover is open, too.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
