package com.ati.portal.core.network

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class PortalHtmlParserTest {
    @Test
    fun parseHiddenFields_returnsAspNetFieldsWhenPresent() {
        val html = """
            <input type="hidden" name="__VIEWSTATE" value="view-state" />
            <input type="hidden" name="__VIEWSTATEGENERATOR" value="generator" />
            <input type="hidden" name="__EVENTVALIDATION" value="validation" />
        """.trimIndent()

        val fields = PortalHtmlParser.parseHiddenFields(html)

        assertNotNull(fields)
        assertEquals("view-state", fields?.viewState)
        assertEquals("generator", fields?.viewStateGenerator)
        assertEquals("validation", fields?.eventValidation)
    }

    @Test
    fun parseHiddenFields_returnsNullWhenARequiredFieldIsMissing() {
        val html = """
            <input type="hidden" name="__VIEWSTATE" value="view-state" />
            <input type="hidden" name="__VIEWSTATEGENERATOR" value="generator" />
        """.trimIndent()

        assertNull(PortalHtmlParser.parseHiddenFields(html))
    }

    @Test
    fun parseStudent_usesSuffixSelectorsForAspNetIds() {
        val html = """
            <span id="ctl00_lblAdSoyad">Ada Yılmaz</span>
            <span id="ctl00_lblOgrenciNo">202600001</span>
            <span id="ctl00_lblFakulte">Mühendislik Fakültesi</span>
            <span id="ctl00_lblBolum">Bilgisayar Mühendisliği</span>
            <span id="ctl00_lblOrtalama">3.42</span>
        """.trimIndent()

        val student = PortalHtmlParser.parseStudent(html)

        assertNotNull(student)
        assertEquals("Ada Yılmaz", student?.name)
        assertEquals("202600001", student?.studentId)
        assertEquals("Mühendislik Fakültesi", student?.faculty)
        assertEquals("Bilgisayar Mühendisliği", student?.department)
        assertEquals("3.42", student?.gpa)
    }

    @Test
    fun parseSemesters_extractsSelectedSemesterOptions() {
        val html = """
            <select id="ctl00_ddlYilDonem">
              <option value="2025_1" selected>2025-2026 Güz</option>
              <option value="2024_2">2024-2025 Bahar</option>
            </select>
        """.trimIndent()

        val semesters = PortalHtmlParser.parseSemesters(html)

        assertEquals(2, semesters.size)
        assertEquals("2025_1", semesters[0].value)
        assertEquals("2025-2026 Güz", semesters[0].label)
        assertEquals(true, semesters[0].isSelected)
        assertEquals(false, semesters[1].isSelected)
    }
}
