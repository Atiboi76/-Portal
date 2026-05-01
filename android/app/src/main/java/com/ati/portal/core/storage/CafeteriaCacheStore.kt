package com.ati.portal.core.storage

import android.content.Context
import android.content.SharedPreferences
import com.ati.portal.core.model.CafeteriaMenu
import com.ati.portal.core.model.Meal
import com.ati.portal.core.model.MealDay
import com.ati.portal.core.model.PriceRow
import org.json.JSONArray
import org.json.JSONObject

class CafeteriaCacheStore(context: Context) {
    private val preferences: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFERENCES_NAME,
        Context.MODE_PRIVATE
    )

    fun save(menu: CafeteriaMenu) {
        preferences.edit()
            .putString(MENU_KEY, menu.toJson().toString())
            .apply()
    }

    fun load(): CafeteriaMenu? {
        val payload = preferences.getString(MENU_KEY, null) ?: return null
        return runCatching { JSONObject(payload).toMenu() }.getOrNull()
    }

    private fun CafeteriaMenu.toJson(): JSONObject {
        return JSONObject()
            .put("mealDays", JSONArray().also { array ->
                mealDays.forEach { day ->
                    array.put(
                        JSONObject()
                            .put("id", day.id)
                            .put("date", day.date)
                            .put("dayName", day.dayName)
                            .put("totalCalories", day.totalCalories)
                            .put("meals", JSONArray().also { mealsArray ->
                                day.meals.forEach { meal ->
                                    mealsArray.put(
                                        JSONObject()
                                            .put("id", meal.id)
                                            .put("name", meal.name)
                                            .put("calories", meal.calories)
                                    )
                                }
                            })
                    )
                }
            })
            .put("prices", JSONArray().also { array ->
                prices.forEach { price ->
                    array.put(
                        JSONObject()
                            .put("id", price.id)
                            .put("category", price.category)
                            .put("price", price.price)
                    )
                }
            })
    }

    private fun JSONObject.toMenu(): CafeteriaMenu {
        return CafeteriaMenu(
            mealDays = optJSONArray("mealDays").toMealDays(),
            prices = optJSONArray("prices").toPrices()
        )
    }

    private fun JSONArray?.toMealDays(): List<MealDay> {
        if (this == null) return emptyList()
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    MealDay(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        date = item.optString("date"),
                        dayName = item.optString("dayName"),
                        totalCalories = item.optString("totalCalories"),
                        meals = item.optJSONArray("meals").toMeals()
                    )
                )
            }
        }
    }

    private fun JSONArray?.toMeals(): List<Meal> {
        if (this == null) return emptyList()
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    Meal(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        name = item.optString("name"),
                        calories = item.optString("calories")
                    )
                )
            }
        }
    }

    private fun JSONArray?.toPrices(): List<PriceRow> {
        if (this == null) return emptyList()
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    PriceRow(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        category = item.optString("category"),
                        price = item.optString("price")
                    )
                )
            }
        }
    }

    private companion object {
        const val PREFERENCES_NAME = "cubis_cafeteria_cache"
        const val MENU_KEY = "cafeteria_menu"
    }
}
