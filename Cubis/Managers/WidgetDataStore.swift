import Foundation

#if canImport(WidgetKit)
import WidgetKit
#endif

enum WidgetDataStore {
    static let appGroupIdentifier = "group.atibo.cubis"
    static let mealDaysKey = "widget_meal_days"
    static let appMealDaysKey = "widget_app_meal_days"
    static let scheduleItemsKey = "widget_schedule_items"

    private static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }

    static func saveMealDays(_ days: [MealDay]) {
        save(days, forKey: mealDaysKey)
        save(days, forKey: appMealDaysKey)
    }

    static func saveSchedule(_ items: [ScheduleItem]) {
        save(items, forKey: scheduleItemsKey)
    }

    static func clearPrivateSnapshots() {
        sharedDefaults?.removeObject(forKey: scheduleItemsKey)
        reloadWidgets()
    }

    private static func save<T: Encodable>(_ value: T, forKey key: String) {
        guard let encoded = try? JSONEncoder().encode(value) else { return }
        sharedDefaults?.set(encoded, forKey: key)
        reloadWidgets()
    }

    private static func reloadWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
