package com.ati.portal.core.model

import org.junit.Assert.assertEquals
import org.junit.Test

class CafeteriaParserTest {
    @Test
    fun parseMenu_extractsMealDaysAndPrices() {
        val html = """
            <html>
              <body>
                <font size="6"><a>01.05.2026<br>Cuma</a></font>
                <ul>
                  <li><a>Mercimek Çorba<br>120 Kalori</a></li>
                  <li><a>Tavuk Sote<br>350 Kalori</a></li>
                </ul>
                <span>Toplam 470 Kalori</span>
                <table class="table-bordered">
                  <tr><td>ÖĞRENCİ</td><td>₺30</td></tr>
                  <tr><td>PERSONEL</td><td>₺75</td></tr>
                </table>
              </body>
            </html>
        """.trimIndent()

        val menu = CafeteriaParser.parseMenu(html)

        assertEquals(1, menu.mealDays.size)
        assertEquals("01.05.2026", menu.mealDays.single().date)
        assertEquals("Cuma", menu.mealDays.single().dayName)
        assertEquals("Toplam 470 Kalori", menu.mealDays.single().totalCalories)
        assertEquals(2, menu.mealDays.single().meals.size)
        assertEquals("Mercimek Çorba", menu.mealDays.single().meals[0].name)
        assertEquals("120 Kalori", menu.mealDays.single().meals[0].calories)

        assertEquals(2, menu.prices.size)
        assertEquals("ÖĞRENCİ", menu.prices[0].category)
        assertEquals("₺30", menu.prices[0].price)
    }
}
