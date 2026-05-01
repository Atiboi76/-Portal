import Foundation

class LocalDatabaseManager {
    static let shared = LocalDatabaseManager()
    
    private let studentKey = "saved_student_data"
    private let coursesKey = "saved_courses_data"
    private let attendanceKey = "saved_attendance_data"
    private let examsKey = "saved_exam_events"
    private let examsUpdateKey = "saved_exam_update_date"
    private let scheduleKey = "saved_schedule_items"
    
    private init() {}
    
    // MARK: - Key Generator
    private func userKey(_ key: String) -> String {
        if let studentId = getStudent()?.studentId {
            return "user_\(studentId)_\(key)"
        }
        return key
    }
    
    // MARK: - Öğrenci Bilgisi Önbelleği
    // Öğrenci bilgisi 'ana anahtar' olduğu için ön ek almaz, kimin giriş yaptığını belirler.
    func saveStudent(_ student: Student) {
        if let encoded = try? JSONEncoder().encode(student) {
            UserDefaults.standard.set(encoded, forKey: studentKey)
        }
    }
    
    func getStudent() -> Student? {
        if let data = UserDefaults.standard.data(forKey: studentKey),
           let decoded = try? JSONDecoder().decode(Student.self, from: data) {
            return decoded
        }
        return nil
    }
    
    // MARK: - Dersler/Notlar Önbelleği
    func saveCourses(_ courses: [Course]) {
        let oldCourses = getCourses()
        let gradeChanges = GradeChangeDetector.detectChanges(oldCourses: oldCourses, newCourses: courses)

        if let encoded = try? JSONEncoder().encode(courses) {
            UserDefaults.standard.set(encoded, forKey: userKey(coursesKey))
        }

        notifyGradeChangesIfNeeded(gradeChanges)
    }
    
    func getCourses() -> [Course] {
        if let data = UserDefaults.standard.data(forKey: userKey(coursesKey)),
           let decoded = try? JSONDecoder().decode([Course].self, from: data) {
            return decoded
        }
        return []
    }
    
    // MARK: - Devamsızlık Takibi (Manuel Önbellek)
    func saveAttendance(for courseCode: String, hours: Int) {
        var currentAttendance = getAttendances()
        currentAttendance[courseCode] = hours
        if let encoded = try? JSONEncoder().encode(currentAttendance) {
            UserDefaults.standard.set(encoded, forKey: userKey(attendanceKey))
        }
    }
    
    func getAttendances() -> [String: Int] {
        if let data = UserDefaults.standard.data(forKey: userKey(attendanceKey)),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            return decoded
        }
        return [:]
    }
    
    func getAttendance(for courseCode: String) -> Int {
        return getAttendances()[courseCode] ?? 0
    }
    
    // MARK: - Sınav Takvimi Önbelleği
    func saveExams(_ exams: [ExamEvent]) {
        if let encoded = try? JSONEncoder().encode(exams) {
            UserDefaults.standard.set(encoded, forKey: userKey(examsKey))
            UserDefaults.standard.set(Date(), forKey: userKey(examsUpdateKey))
        }

        ExamNotificationManager.shared.rescheduleNotifications(for: exams)
    }
    
    func getExams() -> [ExamEvent] {
        let updateKey = userKey(examsUpdateKey)
        let dataKey = userKey(examsKey)
        
        if let updateDate = UserDefaults.standard.object(forKey: updateKey) as? Date {
            let daysSinceUpdate = Calendar.current.dateComponents([.day], from: updateDate, to: Date()).day ?? 0
            if daysSinceUpdate >= 14 {
                clearExams(dataKey: dataKey, updateKey: updateKey)
                return []
            }
        }
        
        if let data = UserDefaults.standard.data(forKey: dataKey),
           let decoded = try? JSONDecoder().decode([ExamEvent].self, from: data) {
            return decoded
        }
        return []
    }
    
    private func clearExams(dataKey: String, updateKey: String) {
        UserDefaults.standard.removeObject(forKey: dataKey)
        UserDefaults.standard.removeObject(forKey: updateKey)
        ExamNotificationManager.shared.cancelAllExamNotifications()
    }
    
    // MARK: - Ders Programı Önbelleği
    func saveSchedule(_ items: [ScheduleItem]) {
        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: userKey(scheduleKey))
        }
        WidgetDataStore.saveSchedule(items)
    }
    
    func getSchedule() -> [ScheduleItem] {
        if let data = UserDefaults.standard.data(forKey: userKey(scheduleKey)),
           let decoded = try? JSONDecoder().decode([ScheduleItem].self, from: data) {
            return decoded
        }
        return []
    }
    
    // Çıkış yapıldığında verileri temizle
    func clearAllData() {
        // O anki kullanıcının verilerini temizle
        let currentStatusKey = studentKey
        let cKey = userKey(coursesKey)
        let aKey = userKey(attendanceKey)
        let eKey = userKey(examsKey)
        let euKey = userKey(examsUpdateKey)
        let sKey = userKey(scheduleKey)
        
        UserDefaults.standard.removeObject(forKey: cKey)
        UserDefaults.standard.removeObject(forKey: aKey)
        UserDefaults.standard.removeObject(forKey: eKey)
        UserDefaults.standard.removeObject(forKey: euKey)
        UserDefaults.standard.removeObject(forKey: sKey)
        ExamNotificationManager.shared.cancelAllExamNotifications()
        WidgetDataStore.clearPrivateSnapshots()
        
        // Ana kullanıcı bilgisini en son temizle
        UserDefaults.standard.removeObject(forKey: currentStatusKey)
    }

    private func notifyGradeChangesIfNeeded(_ changes: [GradeChangeDetector.Change]) {
        guard !changes.isEmpty else { return }

        Task { @MainActor in
            InAppNotificationManager.shared.show(
                title: LanguageManager.shared.s("grade_change_title"),
                message: GradeChangeDetector.notificationMessage(for: changes),
                systemImage: "sparkles"
            )
        }
    }
}
