import Foundation
import SwiftSoup
import Alamofire

class CafeteriaService {
    static let shared = CafeteriaService()
    
    private let baseUrl = "https://yemekhane.cu.edu.tr"
    
    // MARK: - Aylık Yemek Listesini Çek
    func fetchMealList(completion: @escaping (Result<[MealDay], Error>) -> Void) {
        AF.request(baseUrl, method: .get).responseData { response in
            switch response.result {
            case .success(let data):
                // Site Windows-1254 (Türkçe) kodlaması kullanıyor
                let encoding = String.Encoding.windowsCP1254
                guard let html = String(data: data, encoding: encoding) ?? String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
                    completion(.success([]))
                    return
                }
                
                do {
                    let document = try SwiftSoup.parse(html)
                    var mealDays: [MealDay] = []
                    
                    // Her günün başlığı <font size="6"> içindeki <a> etiketinde
                    let dayHeaders = try document.select("font[size=6] > a")
                    
                    // HTML tag temizleme yardımcısı
                    func stripHtml(_ input: String) -> String {
                        return input
                            .replacingOccurrences(of: "<br>", with: "\n", options: .caseInsensitive)
                            .replacingOccurrences(of: "<br/>", with: "\n", options: .caseInsensitive)
                            .replacingOccurrences(of: "<br />", with: "\n", options: .caseInsensitive)
                            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                    
                    for header in dayHeaders {
                        // HTML'den tarih ve gün adını ayıkla
                        let headerHtml = try header.html()
                        let cleaned = stripHtml(headerHtml)
                        let lines = cleaned.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                        
                        let dateStr = lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                        let dayName = lines.count > 1 ? lines.last!.trimmingCharacters(in: .whitespacesAndNewlines) : ""
                        
                        if dateStr.isEmpty { continue }
                        
                        // Bu başlığın parent elementinden sonraki <ul> bloğunu bul
                        guard let fontParent = header.parent() else { continue }
                        
                        // Yemek listesini bulmak için bir sonraki <ul> kardeş elementi ara
                        var meals: [Meal] = []
                        var totalCalories = ""
                        
                        var nextSibling = try fontParent.nextElementSibling()
                        while let sibling = nextSibling {
                            let tagName = sibling.tagName()
                            
                            if tagName == "ul" {
                                let items = try sibling.select("li > a")
                                for item in items {
                                    let itemHtml = try item.html()
                                    let itemCleaned = stripHtml(itemHtml)
                                    let itemLines = itemCleaned.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                                    
                                    let mealName = itemLines.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                                    let cal = itemLines.count > 1 ? itemLines.last!.trimmingCharacters(in: .whitespacesAndNewlines) : ""
                                    
                                    if !mealName.isEmpty {
                                        meals.append(Meal(name: mealName, calories: cal))
                                    }
                                }
                                break
                            }
                            
                            nextSibling = try sibling.nextElementSibling()
                        }
                        
                        // Toplam kaloriyi bul
                        var spanSibling = try fontParent.nextElementSibling()
                        while let sp = spanSibling {
                            let spText = try sp.text()
                            if spText.contains("Toplam") {
                                totalCalories = spText
                                break
                            }
                            if sp.tagName() == "font" { break }
                            spanSibling = try sp.nextElementSibling()
                        }
                        
                        if !meals.isEmpty {
                            // Gün adını tarihten hesapla (HTML'den gelmeyebiliyor)
                            var resolvedDayName = dayName
                            if resolvedDayName.isEmpty {
                                let df = DateFormatter()
                                df.dateFormat = "dd.MM.yyyy"
                                df.locale = Locale(identifier: "tr_TR")
                                if let date = df.date(from: dateStr) {
                                    let dayFormatter = DateFormatter()
                                    dayFormatter.locale = Locale(identifier: "tr_TR")
                                    dayFormatter.dateFormat = "EEEE"
                                    resolvedDayName = dayFormatter.string(from: date).capitalized
                                }
                            }
                            
                            // Toplam kalori bulunamadıysa tek tek topla
                            var resolvedTotalCal = totalCalories
                            if resolvedTotalCal.isEmpty {
                                let sum = meals.compactMap { meal -> Int? in
                                    let digits = meal.calories.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                                    return Int(digits)
                                }.reduce(0, +)
                                if sum > 0 {
                                    resolvedTotalCal = "Toplam \(sum) Kalori"
                                }
                            }
                            
                            mealDays.append(MealDay(
                                date: dateStr,
                                dayName: resolvedDayName,
                                meals: meals,
                                totalCalories: resolvedTotalCal
                            ))
                        }
                    }
                    
                    completion(.success(mealDays))
                    
                } catch {
                    print("Yemekhane parse hatası: \(error)")
                    completion(.failure(error))
                }
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Ücret Tablosunu Çek
    func fetchPrices(completion: @escaping (Result<[PriceRow], Error>) -> Void) {
        AF.request(baseUrl, method: .get).responseData { response in
            switch response.result {
            case .success(let data):
                let encoding = String.Encoding.windowsCP1254
                guard let html = String(data: data, encoding: encoding) ?? String(data: data, encoding: .utf8) else {
                    completion(.success([]))
                    return
                }
                
                do {
                    let document = try SwiftSoup.parse(html)
                    var prices: [PriceRow] = []
                    
                    // Ücret tablosunu bul
                    let tables = try document.select("table.table-bordered")
                    
                    for table in tables {
                        let rows = try table.select("tr")
                        for row in rows {
                            let cells = try row.select("td")
                            if cells.count >= 2 {
                                let category = try cells[0].text().trimmingCharacters(in: .whitespacesAndNewlines)
                                let price = try cells[1].text().trimmingCharacters(in: .whitespacesAndNewlines)
                                
                                // Boş satırları ve başlık satırlarını atla
                                if !category.isEmpty && !price.isEmpty && price.contains("₺") {
                                    prices.append(PriceRow(category: category, price: price))
                                }
                            }
                        }
                    }
                    
                    completion(.success(prices))
                    
                } catch {
                    completion(.failure(error))
                }
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
}
