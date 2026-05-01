package com.ati.portal.core.model

import org.junit.Assert.assertEquals
import org.junit.Test

class TranscriptParserTest {
    @Test
    fun parse_extractsGpaSemestersCoursesAndSurveyLinks() {
        val html = """
            <table class="table-striped">
              <tr><th>Genel Not Ortalaması: 3.42</th></tr>
            </table>
            <table class="table-striped">
              <tr><th>1. Yarıyıl - 2025</th></tr>
              <tr><th>Kod</th><th>Ad</th><th>Not</th><th>AKTS</th></tr>
              <tr><td>BM101</td><td>Programlamaya Giriş</td><td>AA</td><td>6</td></tr>
              <tr><td>MAT101</td><td>Matematik</td><td><a href="/Ogrenci/Anketler/123">Doldur</a></td><td>5</td></tr>
              <tr><th>Toplam AKTS</th><td>11</td></tr>
            </table>
        """.trimIndent()

        val transcript = TranscriptParser.parse(html)

        assertEquals("3.42", transcript.overallGpa)
        assertEquals(1, transcript.semesters.size)
        assertEquals("1. Yarıyıl", transcript.semesters.single().name)
        assertEquals("11", transcript.semesters.single().totalEcts)
        assertEquals(2, transcript.semesters.single().courses.size)

        val firstCourse = transcript.semesters.single().courses[0]
        assertEquals("BM101", firstCourse.code)
        assertEquals("Programlamaya Giriş", firstCourse.name)
        assertEquals("AA", firstCourse.grade)
        assertEquals("6", firstCourse.ects)

        val surveyCourse = transcript.semesters.single().courses[1]
        assertEquals("Anketi Doldur", surveyCourse.grade)
        assertEquals("/Ogrenci/Anketler/123", surveyCourse.surveyPath)
    }
}
