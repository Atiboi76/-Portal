import SwiftUI
import WidgetKit

private enum WidgetSharedStore {
    static let appGroupIdentifier = "group.atibo.cubis"
    static let mealDaysKey = "widget_meal_days"
    static let appMealDaysKey = "widget_app_meal_days"
    static let scheduleItemsKey = "widget_schedule_items"

    static func mealDays() -> [WidgetMealDay] {
        decode([WidgetMealDay].self, forKey: mealDaysKey) ?? []
    }

    static func appMealDays() -> [WidgetMealDay] {
        decode([WidgetMealDay].self, forKey: appMealDaysKey) ?? []
    }

    static func saveFetchedMealDays(_ days: [WidgetMealDay]) {
        save(days, forKey: mealDaysKey)
    }

    static func scheduleItems() -> [WidgetScheduleItem] {
        decode([WidgetScheduleItem].self, forKey: scheduleItemsKey) ?? []
    }

    private static func save<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults(suiteName: appGroupIdentifier)?.set(data, forKey: key)
    }

    private static func decode<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = UserDefaults(suiteName: appGroupIdentifier)?.data(forKey: key) else {
            return nil
        }
        return try? JSONDecoder().decode(type, from: data)
    }
}

private struct WidgetMeal: Identifiable, Codable {
    var id = UUID()
    let name: String
    let calories: String
}

private struct WidgetMealDay: Identifiable, Codable {
    var id = UUID()
    let date: String
    let dayName: String
    let meals: [WidgetMeal]
    let totalCalories: String
}

private struct WidgetScheduleItem: Identifiable, Codable {
    let id: UUID
    let courseName: String
    let courseCode: String
    let room: String
    var timeBlock: String
    var day: String
}

private struct CafeteriaEntry: TimelineEntry {
    let date: Date
    let mealDay: WidgetMealDay?
    let hasCachedData: Bool
}

private struct TodayScheduleEntry: TimelineEntry {
    let date: Date
    let items: [WidgetScheduleItem]
    let hasCachedData: Bool
}

private struct CafeteriaProvider: TimelineProvider {
    func placeholder(in context: Context) -> CafeteriaEntry {
        CafeteriaEntry(date: Date(), mealDay: .placeholder, hasCachedData: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (CafeteriaEntry) -> Void) {
        completion(cachedEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CafeteriaEntry>) -> Void) {
        let appDays = WidgetSharedStore.appMealDays()

        WidgetCafeteriaClient.fetchMealDays { result in
            let mealDay: WidgetMealDay?
            let hasCachedData: Bool

            switch result {
            case .success(let fetchedDays) where !fetchedDays.isEmpty:
                WidgetSharedStore.saveFetchedMealDays(fetchedDays)
                mealDay = fetchedDays.currentMealDayExact()
                    ?? appDays.currentMealDayTrusted()
                    ?? WidgetSharedStore.mealDays().currentMealDayExact()
                    ?? appDays.nextAvailableMealDay()
                hasCachedData = true
            default:
                let fetchedCache = WidgetSharedStore.mealDays()
                mealDay = appDays.currentMealDayTrusted()
                    ?? fetchedCache.currentMealDayExact()
                    ?? appDays.nextAvailableMealDay()
                    ?? fetchedCache.nextAvailableMealDay()
                hasCachedData = !appDays.isEmpty || !fetchedCache.isEmpty
            }

            let entry = CafeteriaEntry(date: Date(), mealDay: mealDay, hasCachedData: hasCachedData)
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date().addingTimeInterval(14_400)
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        }
    }

    private func cachedEntry() -> CafeteriaEntry {
        let appDays = WidgetSharedStore.appMealDays()
        let fetchedDays = WidgetSharedStore.mealDays()
        let mealDay = appDays.currentMealDayTrusted()
            ?? fetchedDays.currentMealDayExact()
            ?? appDays.nextAvailableMealDay()
            ?? fetchedDays.nextAvailableMealDay()
        return CafeteriaEntry(date: Date(), mealDay: mealDay, hasCachedData: !appDays.isEmpty || !fetchedDays.isEmpty)
    }
}

private struct TodayScheduleProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayScheduleEntry {
        TodayScheduleEntry(date: Date(), items: .placeholder, hasCachedData: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayScheduleEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayScheduleEntry>) -> Void) {
        let entry = makeEntry()
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func makeEntry() -> TodayScheduleEntry {
        let allItems = WidgetSharedStore.scheduleItems()
        let todayItems = allItems
            .filter { $0.day.normalizedTurkish == Date.currentTurkishDayName.normalizedTurkish }
            .sorted { $0.timeBlock < $1.timeBlock }
        return TodayScheduleEntry(date: Date(), items: todayItems, hasCachedData: !allItems.isEmpty)
    }
}

struct CafeteriaWidget: Widget {
    let kind = "CubisCafeteriaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CafeteriaProvider()) { entry in
            CafeteriaWidgetView(entry: entry)
        }
        .configurationDisplayName("Yemekhane")
        .description("Bugünkü yemekhane menüsünü gösterir.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TodayScheduleWidget: Widget {
    let kind = "CubisTodayScheduleWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayScheduleProvider()) { entry in
            TodayScheduleWidgetView(entry: entry)
        }
        .configurationDisplayName("Bugünkü Dersler")
        .description("Bugünkü ders programını gösterir.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct CafeteriaWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CafeteriaEntry

    var body: some View {
        WidgetShell(systemImage: "fork.knife", title: "Yemekhane") {
            if let mealDay = entry.mealDay {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(mealDay.dayName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                        Spacer(minLength: 6)
                        Text(mealDay.date)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(mealDay.meals.prefix(family == .systemSmall ? 3 : 5)) { meal in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(.green.opacity(0.65))
                                .frame(width: 5, height: 5)
                            Text(meal.name)
                                .font(.caption2.weight(.medium))
                                .lineLimit(1)
                        }
                    }

                    if family == .systemMedium, !mealDay.totalCalories.isEmpty {
                        Text(mealDay.totalCalories)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                EmptyStateText(entry.hasCachedData ? "Bugün menü yok" : "Menü alınamadı")
            }
        }
        .widgetURL(URL(string: "cubis://cafeteria"))
    }
}

private enum WidgetCafeteriaClient {
    private static let menuURL = URL(string: "https://yemekhane.cu.edu.tr")!

    static func fetchMealDays(completion: @escaping (Result<[WidgetMealDay], Error>) -> Void) {
        URLSession.shared.dataTask(with: menuURL) { data, _, error in
            if let error {
                completion(.failure(error))
                return
            }

            guard let data,
                  let html = String(data: data, encoding: .windowsCP1254)
                    ?? String(data: data, encoding: .utf8)
                    ?? String(data: data, encoding: .isoLatin1) else {
                completion(.success([]))
                return
            }

            completion(.success(parseMealDays(from: html)))
        }.resume()
    }

    private static func parseMealDays(from html: String) -> [WidgetMealDay] {
        let sectionPattern = #"(?is)<font[^>]*size\s*=\s*["']?6["']?[^>]*>\s*<a[^>]*>(.*?)</a>\s*</font>(.*?)(?=<font[^>]*size\s*=\s*["']?6["']?[^>]*>\s*<a|$)"#
        let sections = matches(pattern: sectionPattern, in: html)

        return sections.compactMap { section in
            guard section.count >= 3 else { return nil }

            let headerLines = cleanText(section[1]).nonEmptyLines
            guard let date = headerLines.first, !date.isEmpty else { return nil }

            let sectionBody = section[2]
            let mealItems = firstMatch(pattern: #"(?is)<ul[^>]*>(.*?)</ul>"#, in: sectionBody)
                .map { meals(from: $0) } ?? []
            guard !mealItems.isEmpty else { return nil }

            let dayName = headerLines.dropFirst().last ?? dayNameForDateString(date)
            let totalCalories = totalCalories(from: sectionBody, meals: mealItems)

            return WidgetMealDay(
                date: date,
                dayName: dayName.isEmpty ? dayNameForDateString(date) : dayName,
                meals: mealItems,
                totalCalories: totalCalories
            )
        }
    }

    private static func meals(from ulHtml: String) -> [WidgetMeal] {
        let itemPattern = #"(?is)<li[^>]*>\s*<a[^>]*>(.*?)</a>\s*</li>"#
        return matches(pattern: itemPattern, in: ulHtml).compactMap { match in
            guard match.count >= 2 else { return nil }
            let lines = cleanText(match[1]).nonEmptyLines
            guard let name = lines.first, !name.isEmpty else { return nil }
            return WidgetMeal(name: name, calories: lines.dropFirst().last ?? "")
        }
    }

    private static func totalCalories(from html: String, meals: [WidgetMeal]) -> String {
        let text = cleanText(html)
        if let range = text.range(of: #"Toplam\s+\d+\s+\w+"#, options: .regularExpression) {
            return String(text[range])
        }

        let sum = meals
            .compactMap { meal -> Int? in
                let digits = meal.calories.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                return Int(digits)
            }
            .reduce(0, +)
        return sum > 0 ? "Toplam \(sum) Kalori" : ""
    }

    private static func dayNameForDateString(_ value: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy"
        guard let date = formatter.date(from: value) else { return "" }

        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale(identifier: "tr_TR")
        dayFormatter.dateFormat = "EEEE"
        return dayFormatter.string(from: date).capitalized
    }

    private static func cleanText(_ html: String) -> String {
        html
            .replacingOccurrences(of: "<br>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<br/>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<br />", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "&nbsp;", with: " ", options: .caseInsensitive)
            .replacingOccurrences(of: "&amp;", with: "&", options: .caseInsensitive)
            .replacingOccurrences(of: "&#160;", with: " ")
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstMatch(pattern: String, in text: String) -> String? {
        matches(pattern: pattern, in: text).first?.dropFirst().first
    }

    private static func matches(pattern: String, in text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)

        return regex.matches(in: text, range: range).map { match in
            (0..<match.numberOfRanges).compactMap { index in
                guard let range = Range(match.range(at: index), in: text) else { return nil }
                return String(text[range])
            }
        }
    }
}

private extension String {
    var nonEmptyLines: [String] {
        components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

private struct TodayScheduleWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayScheduleEntry

    var body: some View {
        WidgetShell(systemImage: "calendar", title: "Bugünkü Dersler") {
            if entry.items.isEmpty {
                EmptyStateText(entry.hasCachedData ? "Bugün ders yok" : "Program için uygulamayı aç")
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(entry.items.prefix(family == .systemSmall ? 2 : 4)) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.courseName)
                                .font(.caption2.weight(.semibold))
                                .lineLimit(1)
                            HStack(spacing: 4) {
                                Text(item.timeBlock)
                                if !item.room.isEmpty {
                                    Text("•")
                                    Text(item.room)
                                        .lineLimit(1)
                                }
                            }
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .widgetURL(URL(string: "cubis://schedule"))
    }
}

private struct WidgetShell<Content: View>: View {
    let systemImage: String
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.green)
                Text(title)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }

            content
            Spacer(minLength: 0)
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color(.systemBackground), Color.green.opacity(0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

private struct EmptyStateText: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .lineLimit(3)
    }
}

private extension Array where Element == WidgetMealDay {
    func currentMealDayExact() -> WidgetMealDay? {
        currentMealDay(allowDayNameFallback: false)
    }

    func currentMealDayTrusted() -> WidgetMealDay? {
        currentMealDay(allowDayNameFallback: true)
    }

    private func currentMealDay(allowDayNameFallback: Bool) -> WidgetMealDay? {
        if Date.shouldPreferTomorrowMenu,
           let tomorrow = mealDay(offsetBy: 1, allowDayNameFallback: allowDayNameFallback) {
            return tomorrow
        }

        return mealDay(offsetBy: 0, allowDayNameFallback: allowDayNameFallback) ?? nextAvailableMealDay()
    }

    private func mealDay(offsetBy dayOffset: Int, allowDayNameFallback: Bool) -> WidgetMealDay? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy"
        guard let date = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) else {
            return nil
        }
        let target = formatter.string(from: date)

        if let exactMatch = first(where: { $0.date == target }) {
            return exactMatch.correctingDate(target)
        }

        guard allowDayNameFallback else { return nil }

        let targetDayName = Date.turkishDayName(for: date).normalizedTurkish
        return first { $0.dayName.normalizedTurkish == targetDayName }?.correctingDate(target)
    }

    func nextAvailableMealDay() -> WidgetMealDay? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "dd.MM.yyyy"

        return compactMap { mealDay -> (Date, WidgetMealDay)? in
            guard let date = formatter.date(from: mealDay.date) else { return nil }
            return (date, mealDay)
        }
        .filter { Calendar.current.startOfDay(for: $0.0) >= Calendar.current.startOfDay(for: Date()) }
        .sorted { $0.0 < $1.0 }
        .first?.1
    }
}

private extension WidgetMealDay {
    func correctingDate(_ date: String) -> WidgetMealDay {
        guard self.date != date else { return self }

        return WidgetMealDay(
            date: date,
            dayName: dayName,
            meals: meals,
            totalCalories: totalCalories
        )
    }
}

private extension Array where Element == WidgetMeal {
    static var placeholder: [WidgetMeal] {
        [
            WidgetMeal(name: "Mercimek Çorbası", calories: "120 kcal"),
            WidgetMeal(name: "Tavuk Sote", calories: "310 kcal"),
            WidgetMeal(name: "Pirinç Pilavı", calories: "240 kcal")
        ]
    }
}

private extension WidgetMealDay {
    static var placeholder: WidgetMealDay {
        WidgetMealDay(date: "29.04.2026", dayName: "Çarşamba", meals: .placeholder, totalCalories: "670 kcal")
    }
}

private extension Array where Element == WidgetScheduleItem {
    static var placeholder: [WidgetScheduleItem] {
        [
            WidgetScheduleItem(id: UUID(), courseName: "Veri Yapıları", courseCode: "CENG 202", room: "D-204", timeBlock: "09:00-10:45", day: "Çarşamba"),
            WidgetScheduleItem(id: UUID(), courseName: "Mobil Programlama", courseCode: "CENG 318", room: "Lab 2", timeBlock: "13:00-14:45", day: "Çarşamba")
        ]
    }
}

private extension Date {
    static var shouldPreferTomorrowMenu: Bool {
        Calendar.current.component(.hour, from: Date()) >= 18
    }

    static var currentTurkishDayName: String {
        turkishDayName(for: Date())
    }

    static func turkishDayName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
}

private extension String {
    var normalizedTurkish: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "tr_TR"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
}
