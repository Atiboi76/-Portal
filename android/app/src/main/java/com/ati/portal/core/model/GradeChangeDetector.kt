package com.ati.portal.core.model

data class GradeChange(
    val courseName: String,
    val courseCode: String,
    val gradeTitle: String,
    val oldValue: String,
    val newValue: String
)

object GradeChangeDetector {
    fun detectChanges(oldCourses: List<Course>, newCourses: List<Course>): List<GradeChange> {
        if (oldCourses.isEmpty()) return emptyList()

        val oldByCode = oldCourses.associateBy { it.code }
        return newCourses.flatMap { newCourse ->
            val oldCourse = oldByCode[newCourse.code]
            if (oldCourse == null) {
                meaningfulGrades(newCourse)
            } else {
                compare(oldCourse, newCourse)
            }
        }
    }

    fun messageFor(changes: List<GradeChange>): String {
        val first = changes.firstOrNull() ?: return ""
        return if (changes.size == 1) {
            "${first.courseCode} ${first.gradeTitle}: ${first.newValue}"
        } else {
            "${first.courseCode} ${first.gradeTitle}: ${first.newValue} ve ${changes.size - 1} yeni değişiklik"
        }
    }

    private fun compare(oldCourse: Course, newCourse: Course): List<GradeChange> {
        val oldGrades = gradeMap(oldCourse)
        val newGrades = gradeMap(newCourse)

        return newGrades.mapNotNull { (title, newValue) ->
            val oldValue = oldGrades[title] ?: "-"
            if (isMeaningful(newValue) && normalized(oldValue) != normalized(newValue)) {
                GradeChange(
                    courseName = newCourse.name,
                    courseCode = newCourse.code,
                    gradeTitle = title,
                    oldValue = oldValue,
                    newValue = newValue
                )
            } else {
                null
            }
        }
    }

    private fun meaningfulGrades(course: Course): List<GradeChange> {
        return gradeMap(course).mapNotNull { (title, value) ->
            if (isMeaningful(value)) {
                GradeChange(
                    courseName = course.name,
                    courseCode = course.code,
                    gradeTitle = title,
                    oldValue = "-",
                    newValue = value
                )
            } else {
                null
            }
        }
    }

    private fun gradeMap(course: Course): Map<String, String> {
        return buildMap {
            put("Vize", course.midterm)
            put("Final", course.final)
            put("Büt", course.makeUp)
            put("Harf", course.letterGrade)
            course.totalScore?.let { put("Toplam", it) }
            course.extraGrades.forEach { put(it.title, it.score) }
        }
    }

    private fun isMeaningful(value: String): Boolean {
        val text = normalized(value)
        return text.isNotEmpty() && text != "-" && !text.contains("anket", ignoreCase = true)
    }

    private fun normalized(value: String): String {
        return value.replace(",", ".").trim()
    }
}
