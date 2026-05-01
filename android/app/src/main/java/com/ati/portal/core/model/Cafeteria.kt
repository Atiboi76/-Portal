package com.ati.portal.core.model

import java.util.UUID

data class Meal(
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val calories: String
)

data class MealDay(
    val id: String = UUID.randomUUID().toString(),
    val date: String,
    val dayName: String,
    val meals: List<Meal>,
    val totalCalories: String
)

data class PriceRow(
    val id: String = UUID.randomUUID().toString(),
    val category: String,
    val price: String
)

data class CafeteriaMenu(
    val mealDays: List<MealDay>,
    val prices: List<PriceRow>
)
