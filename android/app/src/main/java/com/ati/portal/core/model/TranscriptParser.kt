package com.ati.portal.core.model

import org.jsoup.Jsoup

object TranscriptParser {
    fun parse(html: String): Transcript {
        val document = Jsoup.parse(html)
        var overallGpa = "-"
        val semesters = mutableListOf<TranscriptSemester>()

        document.select("table.table-striped").forEach { table ->
            val rows = table.select("tr")
            if (rows.isEmpty()) return@forEach

            val firstRowText = rows[0].text()
            when {
                firstRowText.contains("Genel Not Ortalaması:") -> {
                    overallGpa = firstRowText.substringAfter("Genel Not Ortalaması:").trim().ifBlank { "-" }
                }

                firstRowText.contains("Yarıyıl") -> {
                    val semesterName = firstRowText.substringBefore("-").trim().ifBlank { "Dönem" }
                    val courses = mutableListOf<TranscriptCourse>()
                    var totalEcts = "0"

                    for (index in 2 until rows.size) {
                        val row = rows[index]
                        val cells = row.select("td, th")
                        val rowText = row.text()

                        if (rowText.contains("Toplam AKTS")) {
                            if (cells.size >= 2) {
                                totalEcts = cells.last()?.text()?.trim()?.ifBlank { "0" } ?: "0"
                            }
                            continue
                        }

                        if (cells.size >= 4) {
                            val code = cells[0].text().trim()
                            val name = cells[1].text().trim()
                            val gradeCell = cells[cells.size - 2]
                            val surveyLink = gradeCell.select("a[href*=Anketler]").first()
                            val grade = if (surveyLink != null) {
                                "Anketi Doldur"
                            } else {
                                gradeCell.text().trim()
                            }
                            val ects = cells.last()?.text()?.trim().orEmpty()

                            if (code.isNotEmpty() && code != "Kod") {
                                courses.add(
                                    TranscriptCourse(
                                        code = code,
                                        name = name,
                                        grade = grade.ifBlank { "-" },
                                        ects = ects.ifBlank { "-" },
                                        surveyPath = surveyLink?.attr("href")
                                    )
                                )
                            }
                        }
                    }

                    semesters.add(
                        TranscriptSemester(
                            name = semesterName,
                            courses = courses,
                            totalEcts = totalEcts
                        )
                    )
                }
            }
        }

        return Transcript(overallGpa = overallGpa, semesters = semesters)
    }
}
