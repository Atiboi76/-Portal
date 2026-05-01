package com.ati.portal.core.model

import org.json.JSONArray
import org.jsoup.Jsoup
import java.time.OffsetDateTime
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException
import java.util.Locale

object ScheduleParser {
    private val turkishDays = listOf("", "Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar")
    private val timeFormatter = DateTimeFormatter.ofPattern("HH:mm", Locale.forLanguageTag("tr-TR"))

    fun parse(html: String): List<ScheduleItem> {
        val json = extractEventsJson(html) ?: return emptyList()
        val events = runCatching { JSONArray(json) }.getOrNull() ?: return emptyList()
        return events.toScheduleItems()
    }

    private fun extractEventsJson(html: String): String? {
        val marker = "var etkinlikler="
        val startIndex = html.indexOf(marker)
        if (startIndex < 0) return null

        val arrayStart = startIndex + marker.length
        val arrayEnd = html.indexOf("];", startIndex)
        if (arrayEnd < arrayStart) return null

        return html.substring(arrayStart, arrayEnd + 1).trim()
    }

    private fun JSONArray.toScheduleItems(): List<ScheduleItem> {
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                runCatching {
                    val title = item.optString("title")
                    val parts = title.split("<br>")
                    val cleanFirst = parts.firstOrNull()
                        ?.replace("📚", "")
                        ?.trim()
                        .orEmpty()
                    val titleParts = cleanFirst.split(" - ")
                    val courseCode = titleParts.firstOrNull()?.trim().orEmpty()
                    val courseName = titleParts.drop(1).joinToString(" - ").trim()
                    val room = parts.getOrNull(2)
                        ?.replace("🏢", "")
                        ?.let { Jsoup.parse(it).text() }
                        ?.trim()
                        ?.ifBlank { null }
                        ?: "Belirtilmemiş"

                    val start = parseDateTime(item.optString("start"))
                    val end = parseDateTime(item.optString("end"))
                    val timeBlock = if (start != null) {
                        val endText = end?.format(timeFormatter).orEmpty()
                        "${start.format(timeFormatter)} - $endText".trim()
                    } else {
                        ""
                    }
                    val day = start?.dayOfWeek?.value?.let { turkishDays.getOrNull(it) }
                        ?: "Pazartesi"

                    add(
                        ScheduleItem(
                            courseName = courseName.ifBlank { cleanFirst.ifBlank { courseCode } },
                            courseCode = courseCode,
                            room = room,
                            timeBlock = timeBlock,
                            day = day
                        )
                    )
                }
            }
        }
    }

    private fun parseDateTime(value: String): OffsetDateTime? {
        if (value.isBlank()) return null
        return try {
            OffsetDateTime.parse(value)
        } catch (_: DateTimeParseException) {
            null
        }
    }
}
