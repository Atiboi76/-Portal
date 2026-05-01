import Foundation

struct GradeChangeDetector {
    struct Change {
        let courseName: String
        let courseCode: String
        let gradeTitle: String
        let oldValue: String
        let newValue: String
    }

    static func detectChanges(oldCourses: [Course], newCourses: [Course]) -> [Change] {
        guard !oldCourses.isEmpty else { return [] }

        var oldByCode: [String: Course] = [:]
        for course in oldCourses {
            oldByCode[course.code] = course
        }
        var changes: [Change] = []

        for newCourse in newCourses {
            guard let oldCourse = oldByCode[newCourse.code] else {
                changes.append(contentsOf: meaningfulGrades(in: newCourse, oldCourse: nil))
                continue
            }

            changes.append(contentsOf: compare(oldCourse: oldCourse, newCourse: newCourse))
        }

        return changes
    }

    static func notificationMessage(for changes: [Change]) -> String {
        guard let first = changes.first else { return "" }

        if changes.count == 1 {
            return "\(first.courseCode) \(first.gradeTitle): \(first.newValue)"
        }

        return "\(first.courseCode) \(first.gradeTitle): \(first.newValue) ve \(changes.count - 1) yeni değişiklik"
    }

    private static func compare(oldCourse: Course, newCourse: Course) -> [Change] {
        let oldGrades = gradeMap(for: oldCourse)
        let newGrades = gradeMap(for: newCourse)

        return newGrades.compactMap { title, newValue in
            let oldValue = oldGrades[title] ?? "-"
            guard isMeaningful(newValue), normalized(oldValue) != normalized(newValue) else {
                return nil
            }

            return Change(
                courseName: newCourse.name,
                courseCode: newCourse.code,
                gradeTitle: title,
                oldValue: oldValue,
                newValue: newValue
            )
        }
    }

    private static func meaningfulGrades(in course: Course, oldCourse: Course?) -> [Change] {
        gradeMap(for: course).compactMap { title, value in
            guard isMeaningful(value) else { return nil }

            return Change(
                courseName: course.name,
                courseCode: course.code,
                gradeTitle: title,
                oldValue: "-",
                newValue: value
            )
        }
    }

    private static func gradeMap(for course: Course) -> [String: String] {
        var grades: [String: String] = [
            "Vize": course.midterm,
            "Final": course.final,
            "Büt": course.makeUp,
            "Harf": course.letterGrade
        ]

        if let totalScore = course.totalScore {
            grades["Toplam"] = totalScore
        }

        for extra in course.extraGrades {
            grades[extra.title] = extra.score
        }

        return grades
    }

    private static func isMeaningful(_ value: String) -> Bool {
        let text = normalized(value)
        return !text.isEmpty && text != "-" && !text.lowercased().contains("anket")
    }

    private static func normalized(_ value: String) -> String {
        value
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
