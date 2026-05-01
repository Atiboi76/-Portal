import BackgroundTasks
import Foundation
import UserNotifications

final class GradeBackgroundRefreshManager {
    static let shared = GradeBackgroundRefreshManager()

    private let taskIdentifier = "atibo.cubis.grade-refresh"
    private let refreshInterval: TimeInterval = 60 * 60
    private let operationQueue = OperationQueue()

    private init() {}

    func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
            guard let task = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }

            self.handle(task: task)
        }
    }

    func scheduleIfNeeded() {
        guard UserDefaults.standard.bool(forKey: "isRememberMeEnabled"),
              KeychainHelper.shared.loadString(key: "savedPassword") != nil,
              !(UserDefaults.standard.string(forKey: "savedStudentId") ?? "").isEmpty else {
            cancel()
            return
        }

        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: refreshInterval)

        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Grade background refresh schedule failed: \(error.localizedDescription)")
        }
    }

    func requestNotificationAuthorizationIfNeeded() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }

            center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    func cancel() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: taskIdentifier)
    }

    private func handle(task: BGAppRefreshTask) {
        scheduleIfNeeded()

        let operation = GradeBackgroundRefreshOperation()
        task.expirationHandler = {
            operation.cancel()
        }

        operation.completionBlock = {
            task.setTaskCompleted(success: !operation.isCancelled)
        }

        operationQueue.addOperation(operation)
    }

    fileprivate func sendNotification(for changes: [GradeChangeDetector.Change]) {
        guard !changes.isEmpty else { return }

        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                self.addNotification(for: changes)
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    if granted {
                        self.addNotification(for: changes)
                    }
                }
            case .denied:
                break
            @unknown default:
                break
            }
        }
    }

    private func addNotification(for changes: [GradeChangeDetector.Change]) {
        let content = UNMutableNotificationContent()
        content.title = LanguageManager.shared.s("grade_background_notification_title")
        content.body = GradeChangeDetector.notificationMessage(for: changes)
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "grade-change-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }
}

private final class GradeBackgroundRefreshOperation: Operation, @unchecked Sendable {
    override func main() {
        guard !isCancelled,
              UserDefaults.standard.bool(forKey: "isRememberMeEnabled"),
              let password = KeychainHelper.shared.loadString(key: "savedPassword") else {
            return
        }

        let studentId = UserDefaults.standard.string(forKey: "savedStudentId") ?? ""
        guard !studentId.isEmpty else { return }

        let semaphore = DispatchSemaphore(value: 0)

        AuthService.shared.login(username: studentId, password: password) { result in
            guard !self.isCancelled else {
                semaphore.signal()
                return
            }

            switch result {
            case .success:
                self.fetchStudentAndGrades {
                    semaphore.signal()
                }
            case .failure:
                semaphore.signal()
            }
        }

        semaphore.wait()
    }

    private func fetchStudentAndGrades(completion: @escaping () -> Void) {
        ScraperService.shared.fetchStudentInfo { studentResult in
            if case .success(let student) = studentResult {
                LocalDatabaseManager.shared.saveStudent(student)
            }

            guard !self.isCancelled else {
                completion()
                return
            }

            let oldCourses = LocalDatabaseManager.shared.getCourses()

            ScraperService.shared.fetchGrades { gradesResult in
                defer { completion() }

                guard !self.isCancelled,
                      case .success(let newCourses) = gradesResult else {
                    return
                }

                let changes = GradeChangeDetector.detectChanges(oldCourses: oldCourses, newCourses: newCourses)
                LocalDatabaseManager.shared.saveCourses(newCourses)

                if !changes.isEmpty {
                    GradeBackgroundRefreshManager.shared.sendNotification(for: changes)
                }
            }
        }
    }
}
