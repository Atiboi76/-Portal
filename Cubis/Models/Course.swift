import Foundation

struct Course: Identifiable, Codable {
    var id: String { code }
    let code: String
    let name: String
    let credit: String
    let midterm: String
    let final: String
    let makeUp: String // Bütünleme
    let letterGrade: String // Harf Notu
    let surveyPath: String? // Anketi Doldur linki (opsiyonel)
    let detailsPath: String? // Ders Detayları linki (opsiyonel)
    let midtermContribution: String? // Ara sınav toplam katkısı (örn: 20,4)
    let finalContribution: String? // Final sınav toplam katkısı (örn: 30,0)
    let totalScore: String? // Başarı Notu Toplamı (örn: 50,4)
    var extraGrades: [ExtraGrade] = [] // Bütünleme, Performans vb.
}

struct ExtraGrade: Identifiable, Codable {
    var id: String { title }
    let title: String
    let score: String
    let contribution: String?
}
