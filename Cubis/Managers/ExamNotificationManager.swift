import Foundation
import UserNotifications

final class ExamNotificationManager {
    static let shared = ExamNotificationManager()

    private let notificationPrefix = "exam-reminder-"

    private init() {}

    func rescheduleNotifications(for events: [ExamEvent]) {
        requestAuthorizationIfNeeded { [weak self] granted in
            guard let self else { return }

            self.cancelAllExamNotifications {
                guard granted else { return }

                let validEvents = events.filter { !$0.isNotFound }
                for event in validEvents {
                    self.scheduleNotifications(for: event)
                }
            }
        }
    }

    func cancelAllExamNotifications(completion: (() -> Void)? = nil) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { [notificationPrefix] requests in
            let identifiers = requests
                .map(\.identifier)
                .filter { $0.hasPrefix(notificationPrefix) }

            center.removePendingNotificationRequests(withIdentifiers: identifiers)
            completion?()
        }
    }

    private func requestAuthorizationIfNeeded(completion: @escaping (Bool) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                completion(true)
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    completion(granted)
                }
            case .denied:
                completion(false)
            @unknown default:
                completion(false)
            }
        }
    }

    private func scheduleNotifications(for event: ExamEvent) {
        guard let examDate = event.examDate else { return }

        let reminders: [(suffix: String, offset: TimeInterval, bodyKey: String)] = [
            ("day-before", -24 * 60 * 60, "exam_notification_day_before"),
            ("hour-before", -60 * 60, "exam_notification_hour_before")
        ]

        for reminder in reminders {
            let fireDate = examDate.addingTimeInterval(reminder.offset)
            guard fireDate > Date() else { continue }

            let content = UNMutableNotificationContent()
            content.title = LanguageManager.shared.s("exam_notification_title")
            content.body = notificationBody(for: event, bodyKey: reminder.bodyKey)
            content.sound = .default

            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(notificationPrefix)\(event.id.uuidString)-\(reminder.suffix)",
                content: content,
                trigger: trigger
            )

            UNUserNotificationCenter.current().add(request)
        }
    }

    private func notificationBody(for event: ExamEvent, bodyKey: String) -> String {
        let template = LanguageManager.shared.s(bodyKey)
        return String(
            format: template,
            event.courseName,
            event.time,
            event.location
        )
    }
}
