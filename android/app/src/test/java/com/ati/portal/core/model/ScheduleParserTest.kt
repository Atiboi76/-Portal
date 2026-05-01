package com.ati.portal.core.model

import org.junit.Assert.assertEquals
import org.junit.Test

class ScheduleParserTest {
    @Test
    fun parse_extractsScheduleEventsFromPortalScript() {
        val html = """
            <script>
            var etkinlikler=[
              {"id":1,"title":"📚 BM101 - Programlamaya Giriş<br>Öğretim Üyesi<br>🏢 Amfi 1","start":"2026-05-04T09:30:00+03:00","end":"2026-05-04T11:00:00+03:00"}
            ];
            </script>
        """.trimIndent()

        val items = ScheduleParser.parse(html)

        assertEquals(1, items.size)
        assertEquals("BM101", items.single().courseCode)
        assertEquals("Programlamaya Giriş", items.single().courseName)
        assertEquals("Amfi 1", items.single().room)
        assertEquals("09:30 - 11:00", items.single().timeBlock)
        assertEquals("Pazartesi", items.single().day)
    }

    @Test
    fun parse_returnsEmptyWhenEventsAreMissing() {
        assertEquals(emptyList<ScheduleItem>(), ScheduleParser.parse("<html></html>"))
    }
}
