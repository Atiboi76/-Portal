package com.ati.portal.core.model

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class ExamImportParserTest {
    @Test
    fun parseOcrText_matchesCourseLinesAndAddsPlaceholders() {
        val courses = listOf(
            course(code = "BM101", name = "Programlamaya Giriş"),
            course(code = "MAT 201", name = "Lineer Cebir")
        )
        val text = """
            12.05.2026 Salı
            BM101 Programlamaya Giriş Vize Sınavı 09:30 Amfi 1
        """.trimIndent()

        val result = ExamImportParser.parseOcrText(text, courses)

        assertEquals(1, result.matchedCount)
        assertEquals(1, result.unmatchedCount)
        assertEquals(2, result.events.size)

        val matched = result.events.first { it.courseCode == "BM101" }
        assertEquals("Programlamaya Giriş", matched.courseName)
        assertEquals("12.05.2026", matched.date)
        assertEquals("09:30", matched.time)
        assertEquals("Amfi 1", matched.location)
        assertEquals(ExamEvent.ExamType.MIDTERM, matched.examType)
        assertFalse(matched.isNotFound)

        val placeholder = result.events.first { it.courseCode == "MAT 201" }
        assertEquals("Lineer Cebir", placeholder.courseName)
        assertEquals("-", placeholder.date)
        assertEquals(true, placeholder.isNotFound)
    }

    @Test
    fun parseOcrText_usesAlternativeOmyOmzPrefix() {
        val courses = listOf(course(code = "OMY101", name = "Mesleki Uygulama"))
        val text = "20/05/2026 OMZ101 Final 14.00 Salon A"

        val result = ExamImportParser.parseOcrText(text, courses)

        assertEquals(1, result.matchedCount)
        assertEquals(0, result.unmatchedCount)
        assertEquals("OMY101", result.events.single().courseCode)
        assertEquals("14:00", result.events.single().time)
        assertEquals(ExamEvent.ExamType.FINAL, result.events.single().examType)
    }

    private fun course(code: String, name: String): Course {
        return Course(
            code = code,
            name = name,
            credit = "3",
            midterm = "-",
            final = "-",
            makeUp = "-",
            letterGrade = "-"
        )
    }
}
