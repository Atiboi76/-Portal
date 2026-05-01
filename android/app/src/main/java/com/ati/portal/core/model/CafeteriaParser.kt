package com.ati.portal.core.model

import org.jsoup.Jsoup
import org.jsoup.nodes.Element
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.format.DateTimeParseException
import java.time.format.TextStyle
import java.util.Locale

object CafeteriaParser {
    private val turkishLocale = Locale.forLanguageTag("tr-TR")
    private val dateFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy", turkishLocale)

    fun parseMenu(html: String): CafeteriaMenu {
        val document = Jsoup.parse(html)
        return CafeteriaMenu(
            mealDays = parseMealDays(document),
            prices = parsePrices(document)
        )
    }

    private fun parseMealDays(document: org.jsoup.nodes.Document): List<MealDay> {
        return document.select("font[size=6] > a").mapNotNull { header ->
            val headerLines = header.html().stripHtmlToLines()
            val date = headerLines.firstOrNull().orEmpty()
            if (date.isBlank()) return@mapNotNull null

            val dayName = headerLines.getOrNull(1).orEmpty().ifBlank { dayNameFor(date) }
            val fontParent = header.parent() ?: return@mapNotNull null
            val meals = findMealList(fontParent)
            if (meals.isEmpty()) return@mapNotNull null

            MealDay(
                date = date,
                dayName = dayName,
                meals = meals,
                totalCalories = findTotalCalories(fontParent).ifBlank { calculateTotalCalories(meals) }
            )
        }
    }

    private fun findMealList(fontParent: Element): List<Meal> {
        var sibling = fontParent.nextElementSibling()
        while (sibling != null) {
            if (sibling.tagName() == "ul") {
                return sibling.select("li > a").mapNotNull { item ->
                    val lines = item.html().stripHtmlToLines()
                    val name = lines.firstOrNull().orEmpty()
                    if (name.isBlank()) {
                        null
                    } else {
                        Meal(
                            name = name,
                            calories = lines.getOrNull(1).orEmpty()
                        )
                    }
                }
            }
            sibling = sibling.nextElementSibling()
        }
        return emptyList()
    }

    private fun findTotalCalories(fontParent: Element): String {
        var sibling = fontParent.nextElementSibling()
        while (sibling != null) {
            val text = sibling.text()
            if (text.contains("Toplam")) return text.trim()
            if (sibling.tagName() == "font") return ""
            sibling = sibling.nextElementSibling()
        }
        return ""
    }

    private fun parsePrices(document: org.jsoup.nodes.Document): List<PriceRow> {
        return document.select("table.table-bordered tr").mapNotNull { row ->
            val cells = row.select("td")
            if (cells.size < 2) return@mapNotNull null
            val category = cells[0].text().trim()
            val price = cells[1].text().trim()
            if (category.isBlank() || price.isBlank() || !price.contains("₺")) {
                null
            } else {
                PriceRow(category = category, price = price)
            }
        }
    }

    private fun String.stripHtmlToLines(): List<String> {
        val withLineBreaks = replace(Regex("""<br\s*/?>""", RegexOption.IGNORE_CASE), "\n")
        return withLineBreaks
            .split("\n")
            .map { Jsoup.parse(it).text().trim() }
            .filter { it.isNotBlank() }
    }

    private fun dayNameFor(date: String): String {
        return try {
            val parsed = LocalDate.parse(date, dateFormatter)
            parsed.dayOfWeek.getDisplayName(TextStyle.FULL, turkishLocale)
                .replaceFirstChar { if (it.isLowerCase()) it.titlecase(turkishLocale) else it.toString() }
        } catch (_: DateTimeParseException) {
            ""
        }
    }

    private fun calculateTotalCalories(meals: List<Meal>): String {
        val total = meals.sumOf { meal ->
            meal.calories.filter(Char::isDigit).toIntOrNull() ?: 0
        }
        return if (total > 0) "Toplam $total Kalori" else ""
    }
}
