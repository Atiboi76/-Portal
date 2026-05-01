package com.ati.portal.core.network

import com.ati.portal.core.model.Course
import com.ati.portal.core.model.ExtraGrade
import com.ati.portal.core.model.SemesterOption
import com.ati.portal.core.model.Student
import org.jsoup.Jsoup

data class HiddenFields(
    val viewState: String,
    val viewStateGenerator: String,
    val eventValidation: String
)

object PortalHtmlParser {
    fun parseHiddenFields(html: String): HiddenFields? {
        val document = Jsoup.parse(html)
        val viewState = document.select("input[name=__VIEWSTATE]").attr("value")
        val viewStateGenerator = document.select("input[name=__VIEWSTATEGENERATOR]").attr("value")
        val eventValidation = document.select("input[name=__EVENTVALIDATION]").attr("value")

        return if (viewState.isNotEmpty() && viewStateGenerator.isNotEmpty() && eventValidation.isNotEmpty()) {
            HiddenFields(viewState, viewStateGenerator, eventValidation)
        } else {
            null
        }
    }

    fun parseStudent(html: String): Student? {
        val document = Jsoup.parse(html)
        val name = document.select("span[id$=lblAdSoyad]").text().trim()
        val studentId = document.select("span[id$=lblOgrenciNo]").text().trim()

        return if (name.isNotEmpty() && studentId.isNotEmpty()) {
            Student(
                name = name,
                studentId = studentId,
                faculty = document.select("span[id$=lblFakulte]").text().trim(),
                department = document.select("span[id$=lblBolum]").text().trim(),
                gpa = document.select("span[id$=lblOrtalama]").text().trim()
            )
        } else {
            null
        }
    }

    fun parseGrades(html: String): List<Course> {
        val document = Jsoup.parse(html)
        return document.select("div.item").mapNotNull { item ->
            val headerText = item.select("th.baslik-yariyil h5").text().trim()
            if (headerText.isEmpty()) return@mapNotNull null

            val parts = headerText.split("-")
            val code = parts.firstOrNull()?.trim().orEmpty()
            val name = parts.lastOrNull()?.trim()?.ifBlank { headerText } ?: headerText
            val credit = item.select("td:contains(Kredi)").text()
                .replace("Kredi", "")
                .trim()
                .ifBlank { "-" }

            var midterm = "-"
            var final = "-"
            var makeUp = "-"
            var midtermContribution: String? = null
            var finalContribution: String? = null
            var totalScore: String? = null
            var letter = "-"
            var surveyPath: String? = null
            val extraGrades = mutableListOf<ExtraGrade>()

            item.select("table table tbody tr").forEach { row ->
                val columns = row.select("td")
                val rowText = row.text()

                when {
                    rowText.contains("1. Ara Sınav") && columns.size >= 3 -> {
                        midterm = columns[2].text().trim().ifBlank { "-" }
                        if (columns.size >= 4) {
                            midtermContribution = columns[3].text().trim().ifBlank { null }
                        }
                    }

                    rowText.contains("Yıl Sonu Sınavı") && columns.size >= 3 -> {
                        final = columns[2].text().trim().ifBlank { "-" }
                        if (columns.size >= 4) {
                            finalContribution = columns[3].text().trim().ifBlank { null }
                        }
                    }

                    rowText.contains("Bütünleme") && columns.size >= 2 -> {
                        makeUp = row.select("hy").text().trim().ifBlank { "-" }
                        extraGrades.add(
                            ExtraGrade(
                                title = "Büt",
                                score = makeUp,
                                contribution = if (columns.size >= 3) {
                                    columns.last()?.text()?.trim()?.ifBlank { null }
                                } else {
                                    null
                                }
                            )
                        )
                    }

                    (rowText.contains("Performans") || rowText.contains("Uygulama") || rowText.contains("Ödev")) &&
                        !rowText.contains("Ara Sınav") -> {
                        val score = row.select("hy").text().trim().ifBlank { "-" }
                        val rawTitle = row.select("td.text-left").first()?.text() ?: "Ek Not"
                        extraGrades.add(
                            ExtraGrade(
                                title = shortenGradeTitle(rawTitle),
                                score = score,
                                contribution = if (columns.size >= 3) {
                                    columns.last()?.text()?.trim()?.ifBlank { null }
                                } else {
                                    null
                                }
                            )
                        )
                    }

                    row.select("th").text().contains("Başarı Notu") && columns.isNotEmpty() -> {
                        val cell = columns[0]
                        val surveyLink = cell.select("a[href*=Anketler]").first()
                        if (surveyLink != null) {
                            surveyPath = surveyLink.attr("href")
                            letter = "Anketi Doldur"
                        } else {
                            letter = cell.text().trim().ifBlank { "-" }
                        }
                        if (columns.size >= 2) {
                            totalScore = columns[1].text().trim().ifBlank { null }
                        }
                    }
                }
            }

            if (midterm.contains("anket", ignoreCase = true)) midterm = "-"
            if (final.contains("anket", ignoreCase = true)) final = "-"
            if (makeUp.contains("anket", ignoreCase = true)) makeUp = "-"

            Course(
                code = code,
                name = name,
                credit = credit,
                midterm = midterm.ifBlank { "-" },
                final = final.ifBlank { "-" },
                makeUp = makeUp.ifBlank { "-" },
                letterGrade = letter.ifBlank { "-" },
                surveyPath = surveyPath,
                detailsPath = item.select("a[href*=DersDetaylari]").first()?.attr("href"),
                midtermContribution = midtermContribution,
                finalContribution = finalContribution,
                totalScore = totalScore,
                extraGrades = extraGrades
            )
        }
    }

    fun parseSemesters(html: String): List<SemesterOption> {
        val document = Jsoup.parse(html)
        return document.select("select[id$=ddlYilDonem] option").map { option ->
            SemesterOption(
                value = option.attr("value"),
                label = option.text(),
                isSelected = option.hasAttr("selected")
            )
        }.filter { it.value.isNotBlank() && it.label.isNotBlank() }
    }

    private fun shortenGradeTitle(title: String): String {
        if (title.contains("Bütünleme")) return "Büt"
        return title
            .replace("Performans Görevi", "Perf.", ignoreCase = true)
            .replace("Uygulama", "Uyg.", ignoreCase = true)
            .replace("(", "")
            .replace(")", "")
            .replace("  ", " ")
            .trim()
    }
}
