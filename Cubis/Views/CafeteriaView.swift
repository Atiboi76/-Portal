import SwiftUI

struct CafeteriaView: View {
    @State private var mealDays: [MealDay] = []
    @State private var prices: [PriceRow] = []
    @State private var isLoading = true
    @State private var showPriceSheet = false
    @State private var currentIndex: Int = 0
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                if isLoading {
                    ProgressView(lang.s("cafeteria_loading"))
                } else if mealDays.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "fork.knife.circle")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        Text(lang.s("cafeteria_not_found"))
                            .foregroundColor(.secondary)
                    }
                } else {
                    VStack(spacing: 0) {
                        // Üst bilgi barı
                        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                            HStack {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(lang.s("monthly_meal_list"))
                                        .font(.system(.headline, design: .rounded).weight(.semibold))
                                    Text(lang.s("cu_cafeteria"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()

                                Button(action: { showPriceSheet = true }) {
                                    GlassPill(text: lang.s("prices"), tint: Theme.cuGreen, iconSystemName: "turkishlirasign.circle.fill")
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, Theme.Spacing.l)
                        .padding(.top, 8)
                        
                        // Gün sayacı
                        if !mealDays.isEmpty {
                            Text("\(currentIndex + 1) / \(mealDays.count)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                        }
                        
                        // Swipeable Kart Carousel
                        TabView(selection: $currentIndex) {
                            ForEach(Array(mealDays.enumerated()), id: \.element.id) { index, day in
                                ScrollView {
                                    MealDayCard(mealDay: day)
                                        .padding(.top, 8)
                                        .padding(.bottom, 40)
                                }
                                .tag(index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .animation(.easeInOut, value: currentIndex)
                        
                        // Kaydırma ipucu
                        HStack {
                            if currentIndex > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "chevron.left")
                                    Text(mealDays[currentIndex - 1].dayName)
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            if currentIndex < mealDays.count - 1 {
                                HStack(spacing: 4) {
                                    Text(mealDays[currentIndex + 1].dayName)
                                    Image(systemName: "chevron.right")
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 8)
                    }
                    .frame(maxWidth: 800)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(lang.s("cafeteria_title"))
            .onAppear {
                loadData()
            }
            .sheet(isPresented: $showPriceSheet) {
                PriceSheetView(prices: prices)
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private func loadData() {
        CafeteriaService.shared.fetchMealList { result in
            DispatchQueue.main.async {
                self.isLoading = false
                if case .success(let days) = result {
                    self.mealDays = days
                    WidgetDataStore.saveMealDays(days)
                    self.scrollToToday()
                }
            }
        }
        
        CafeteriaService.shared.fetchPrices { result in
            DispatchQueue.main.async {
                if case .success(let priceList) = result {
                    self.prices = priceList
                }
            }
        }
    }
    
    private func scrollToToday() {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        let todayStr = formatter.string(from: Date())
        
        if let index = mealDays.firstIndex(where: { $0.date == todayStr }) {
            currentIndex = index
        }
    }
}

// MARK: - Günlük Yemek Kartı
struct MealDayCard: View {
    let mealDay: MealDay
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
            VStack(alignment: .leading, spacing: 12) {
            // Tarih Başlığı
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(mealDay.dayName)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Theme.cuGreen)
                    Text(mealDay.date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                if !mealDay.totalCalories.isEmpty {
                    GlassPill(text: mealDay.totalCalories, tint: .orange, iconSystemName: "flame.fill")
                }
            }
            
            Divider()
            
            // Yemek Listesi
            ForEach(mealDay.meals) { meal in
                HStack(spacing: 10) {
                    Image(systemName: mealIconName(for: meal.name))
                        .foregroundStyle(Theme.cuGreen)
                        .frame(width: 20)
                    
                    Text(meal.name)
                        .font(.body)
                        .lineLimit(2)
                    
                    Spacer()
                    
                    if !meal.calories.isEmpty {
                        Text(meal.calories)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
    }
    
    // Yemek türüne göre sembolik ikon
    private func mealIconName(for name: String) -> String {
        let lower = name.lowercased()
        if lower.contains("çorba") { return "cup.and.saucer.fill" }
        if lower.contains("pilav") || lower.contains("makarna") || lower.contains("bulgur") { return "leaf.fill" }
        if lower.contains("köfte") || lower.contains("tavuk") || lower.contains("et") || lower.contains("kebap") { return "fork.knife" }
        if lower.contains("tatlı") || lower.contains("helva") || lower.contains("sütlaç") || lower.contains("baklava") { return "birthday.cake.fill" }
        if lower.contains("salata") || lower.contains("yoğurt") || lower.contains("cacık") { return "leaf.circle.fill" }
        if lower.contains("komposto") || lower.contains("hoşaf") { return "drop.fill" }
        return "circle.fill"
    }
}

// MARK: - Ücret Popup Sheet
struct PriceSheetView: View {
    let prices: [PriceRow]
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                ScrollView {
                    VStack(spacing: 0) {
                        // Başlık kartı
                        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                            VStack(spacing: 10) {
                                ZStack {
                                    Circle()
                                        .fill(Theme.cuGreen.opacity(0.12))
                                        .frame(width: 58, height: 58)
                                    Image(systemName: "turkishlirasign.circle.fill")
                                        .font(.title2.weight(.semibold))
                                        .foregroundStyle(Theme.cuGreen)
                                }
                                Text(lang.s("meal_prices_title"))
                                    .font(.system(.title3, design: .rounded).weight(.bold))
                                Text(lang.s("prices_valid_date"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, Theme.Spacing.l)
                        .padding(.top, Theme.Spacing.s)
                        
                        // Ücret Satırları
                        VStack(spacing: 0) {
                            ForEach(prices) { row in
                                HStack {
                                    Text(row.category)
                                        .font(.body)
                                        .lineLimit(3)
                                    Spacer()
                                    Text(row.price)
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(Theme.cuGreen)
                                }
                                .padding()
                                
                                if row.id != prices.last?.id {
                                    Divider().padding(.leading)
                                }
                            }
                        }
                        .background {
                            RoundedRectangle(cornerRadius: Theme.CornerRadius.l, style: .continuous)
                                .fill(.thinMaterial)
                                .overlay {
                                    RoundedRectangle(cornerRadius: Theme.CornerRadius.l, style: .continuous)
                                        .strokeBorder(.white.opacity(0.16), lineWidth: 1)
                                }
                                .shadow(color: .black.opacity(0.10), radius: 18, x: 0, y: 10)
                        }
                        .padding(.horizontal, Theme.Spacing.l)
                        .padding(.top, Theme.Spacing.m)
                        
                        // Öğrenci vurgusu
                        if let studentPrice = prices.first(where: { $0.category.lowercased().contains("öğrenci") && !$0.category.lowercased().contains("ikinci") }) {
                            HStack {
                                Image(systemName: "info.circle.fill")
                                    .foregroundStyle(Theme.cuGreen)
                                Text("\(lang.s("student_price_label")): \(studentPrice.price)")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background {
                                RoundedRectangle(cornerRadius: Theme.CornerRadius.l, style: .continuous)
                                    .fill(Theme.cuGreen.opacity(0.10))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: Theme.CornerRadius.l, style: .continuous)
                                            .strokeBorder(Theme.cuGreen.opacity(0.18), lineWidth: 1)
                                    }
                            }
                            .padding(.horizontal, Theme.Spacing.l)
                            .padding(.top, Theme.Spacing.m)
                        }
                    }
                }
            }
            .navigationTitle(lang.s("price_table_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("close")) {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    CafeteriaView()
}
