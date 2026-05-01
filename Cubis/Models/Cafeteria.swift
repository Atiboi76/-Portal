import Foundation

struct Meal: Identifiable, Codable {
    var id = UUID()
    let name: String
    let calories: String
}

struct MealDay: Identifiable, Codable {
    var id = UUID()
    let date: String       // "30.03.2026"
    let dayName: String    // "Pazartesi"
    let meals: [Meal]
    let totalCalories: String
}

struct PriceRow: Identifiable, Codable {
    var id = UUID()
    let category: String   // "ÖĞRENCİ"
    let price: String      // "₺30"
}
