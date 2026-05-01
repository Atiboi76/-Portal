package com.ati.portal.core.model

import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException
import java.util.Locale
import java.util.UUID

data class ExamEvent(
    val id: String = UUID.randomUUID().toString(),
    val courseName: String,
    val courseCode: String,
    val date: String,
    val time: String,
    val location: String,
    val examType: ExamType,
    val isNotFound: Boolean = false
) {
    val sortTimeMillis: Long?
        get() {
            val parsedDate = parseDate(date) ?: return null
            val parsedTime = parseTime(time) ?: return null
            return parsedDate
                .atTime(parsedTime)
                .atZone(ZoneId.systemDefault())
                .toInstant()
                .toEpochMilli()
        }

    val formattedDate: String
        get() {
            val parsedDate = parseDate(date) ?: return date.ifBlank { "-" }
            val dayName = parsedDate.dayOfWeek.getDisplayName(java.time.format.TextStyle.FULL, TURKISH_LOCALE)
                .replaceFirstChar { if (it.isLowerCase()) it.titlecase(TURKISH_LOCALE) else it.toString() }
            return "$date ($dayName)"
        }

    enum class ExamType(val label: String) {
        MIDTERM("Vize Sınavı"),
        FINAL("Final Sınavı"),
        MAKE_UP("Bütünleme Sınavı"),
        OTHER("Belirtilmemiş")
    }

    companion object {
        private val TURKISH_LOCALE = Locale.forLanguageTag("tr-TR")
        private val dateFormatters = listOf(
            DateTimeFormatter.ofPattern("dd.MM.yyyy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("d.M.yyyy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("dd/MM/yyyy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("d/M/yyyy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("dd-MM-yyyy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("d-M-yyyy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("dd.MM.yy", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("d.M.yy", TURKISH_LOCALE)
        )
        private val timeFormatters = listOf(
            DateTimeFormatter.ofPattern("HH:mm", TURKISH_LOCALE),
            DateTimeFormatter.ofPattern("H:mm", TURKISH_LOCALE)
        )

        private fun parseDate(value: String): LocalDate? {
            val normalized = value.replace(" ", "").trim()
            if (normalized.isBlank() || normalized == "-") return null
            return dateFormatters.firstNotNullOfOrNull { formatter ->
                try {
                    LocalDate.parse(normalized, formatter)
                } catch (_: DateTimeParseException) {
                    null
                }
            }
        }

        private fun parseTime(value: String): LocalTime? {
            val normalized = value.replace(".", ":").trim()
            if (normalized.isBlank() || normalized == "-") return null
            return timeFormatters.firstNotNullOfOrNull { formatter ->
                try {
                    LocalTime.parse(normalized, formatter)
                } catch (_: DateTimeParseException) {
                    null
                }
            }
        }
    }
}
