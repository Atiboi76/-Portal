package com.ati.portal.core.model

object ExamImportParser {
    private val datePattern = Regex("""\b\d{1,2}[./-]\d{1,2}[./-]\d{2,4}\b""")
    private val timePattern = Regex("""(?<!\d)(?:[01]?\d|2[0-3])[:.][0-5]\d(?!\d)""")
    private val instructorPattern = Regex("""\b(PROF|DOÇ|DOC|DR|ARŞ|ARS|ÖĞR|OGR|GÖR|GOR|ÜYESİ|UYESI)\b.*$""", RegexOption.IGNORE_CASE)
    private val noiseWords = listOf("OTURUM", "SINAVI", "SINAV", "VİZE", "VIZE", "FİNAL", "FINAL", "BÜTÜNLEME", "BUTUNLEME", "BÜT", "BUT", "DERSİ", "DERSI", "KODU", "TARİHİ", "TARIHI", "SAATİ", "SAATI", "YERİ", "YERI", "BİNA", "BINA", "PROG")

    fun parseOcrText(text: String, courses: List<Course>): ExamImportResult {
        if (text.isBlank() || courses.isEmpty()) {
            return ExamImportResult(events = emptyList(), matchedCount = 0, unmatchedCount = courses.size)
        }

        val normalizedCourses = courses.map { course ->
            NormalizedCourse(
                course = course,
                normalizedCode = normalizeCourseCode(course.code),
                alternativeCode = alternativePrefixCode(normalizeCourseCode(course.code))
            )
        }

        var currentDate = "-"
        val foundEvents = mutableListOf<ExamEvent>()
        val seenKeys = mutableSetOf<String>()

        text.lineSequence()
            .map { it.trim() }
            .filter { it.isNotBlank() }
            .forEach { line ->
                datePattern.find(line)?.value?.let { currentDate = it }
                val normalizedLine = normalizeCourseCode(line)
                val matchedCourse = normalizedCourses.firstOrNull { candidate ->
                    normalizedLine.contains(candidate.normalizedCode) ||
                        candidate.alternativeCode?.let(normalizedLine::contains) == true
                } ?: return@forEach

                val date = datePattern.find(line)?.value ?: currentDate
                val time = timePattern.find(line)?.value?.replace(".", ":") ?: "-"
                val examType = detectExamType(line)
                val location = cleanLocation(line, matchedCourse.course.code, matchedCourse.course.name, date, time)
                val key = "${matchedCourse.normalizedCode}|$date|$time|${examType.name}"

                if (seenKeys.add(key)) {
                    foundEvents.add(
                        ExamEvent(
                            courseName = matchedCourse.course.name.ifBlank { matchedCourse.course.code },
                            courseCode = matchedCourse.course.code,
                            date = date,
                            time = time,
                            location = location,
                            examType = examType
                        )
                    )
                }
            }

        val foundCodes = foundEvents.map { normalizeCourseCode(it.courseCode) }.toSet()
        val unmatchedEvents = normalizedCourses
            .filterNot { candidate ->
                foundCodes.contains(candidate.normalizedCode) ||
                    candidate.alternativeCode?.let(foundCodes::contains) == true
            }
            .map { candidate ->
                ExamEvent(
                    courseName = candidate.course.name.ifBlank { candidate.course.code },
                    courseCode = candidate.course.code,
                    date = "-",
                    time = "-",
                    location = "-",
                    examType = ExamEvent.ExamType.OTHER,
                    isNotFound = true
                )
            }

        return ExamImportResult(
            events = foundEvents + unmatchedEvents,
            matchedCount = foundEvents.size,
            unmatchedCount = unmatchedEvents.size
        )
    }

    private fun detectExamType(line: String): ExamEvent.ExamType {
        val lower = line.lowercase()
        return when {
            lower.contains("bütünleme") || lower.contains("butunleme") || lower.contains("büt") || lower.contains("but") -> ExamEvent.ExamType.MAKE_UP
            lower.contains("final") || lower.contains("yıl sonu") || lower.contains("yil sonu") || lower.contains("genel") -> ExamEvent.ExamType.FINAL
            lower.contains("vize") || lower.contains("ara sınav") || lower.contains("ara sinav") -> ExamEvent.ExamType.MIDTERM
            else -> ExamEvent.ExamType.MIDTERM
        }
    }

    private fun cleanLocation(line: String, courseCode: String, courseName: String, date: String, time: String): String {
        var value = line
            .replace(courseCode, "", ignoreCase = true)
            .replace(courseName, "", ignoreCase = true)
            .replace(date, "", ignoreCase = true)
            .replace(time, "", ignoreCase = true)
            .replace(time.replace(":", "."), "", ignoreCase = true)
            .replace(instructorPattern, "")

        noiseWords.forEach { word ->
            value = value.replace(word, "", ignoreCase = true)
        }

        value = value
            .replace(Regex("""\s+"""), " ")
            .trim()
            .trim(':', '|', '_', '-', '(', ')', '[', ']', ',', ';')
            .trim()

        return value.ifBlank { "-" }
    }

    private fun normalizeCourseCode(value: String): String {
        return value.replace(Regex("""\s+"""), "").uppercase()
    }

    private fun alternativePrefixCode(code: String): String? {
        return when {
            code.startsWith("OMY") -> code.replaceFirst("OMY", "OMZ")
            code.startsWith("OMZ") -> code.replaceFirst("OMZ", "OMY")
            else -> null
        }
    }

    private data class NormalizedCourse(
        val course: Course,
        val normalizedCode: String,
        val alternativeCode: String?
    )
}

data class ExamImportResult(
    val events: List<ExamEvent>,
    val matchedCount: Int,
    val unmatchedCount: Int
)
