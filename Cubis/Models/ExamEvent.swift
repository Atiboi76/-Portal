import Foundation

struct ExamEvent: Identifiable, Codable {
    var id = UUID()
    var courseName: String
    var courseCode: String
    var date: String // dd.mm.yyyy
    var time: String // hh:mm
    var location: String
    var examType: ExamType
    var isNotFound: Bool = false
    
    enum ExamType: String, Codable {
        case midterm
        case final
        case makeUp
        case other
        
        var localizedKey: String {
            switch self {
            case .midterm: return "exam_type_midterm"
            case .final: return "exam_type_final"
            case .makeUp: return "exam_type_makeup"
            case .other: return "common_not_specified"
            }
        }
    }
    
    // Tarihe göre sıralama için yardımcı özellik
    var sortDate: Date? {
        examDate
    }

    var examDate: Date? {
        let cleanDate = date.replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTime = time.replacingOccurrences(of: ".", with: ":")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard cleanDate != "-", cleanTime != "-" else { return nil }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.timeZone = .current

        let separators = [".", "/", "-"]
        for separator in separators {
            let formats = [
                "dd\(separator)MM\(separator)yyyy HH:mm",
                "d\(separator)M\(separator)yyyy HH:mm",
                "dd\(separator)MM\(separator)yy HH:mm",
                "d\(separator)M\(separator)yy HH:mm"
            ]

            for format in formats {
                formatter.dateFormat = format
                if let parsedDate = formatter.date(from: "\(cleanDate) \(cleanTime)") {
                    return parsedDate
                }
            }
        }

        return nil
    }
    
    var formattedDate: String {
        if date == "-" || date.isEmpty { return date }
        
        // OCR bazen boşluk veya garip karakterler ekleyebilir, temizleyelim
        let cleanDate = date.replacingOccurrences(of: " ", with: "")
                           .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let formatter = DateFormatter()
        let separators = [".", "/", "-"]
        var dateObj: Date? = nil
        
        for sep in separators {
            // Farklı formatları deneyelim (2 veya 4 haneli yıl)
            let formats = ["dd\(sep)MM\(sep)yyyy", "d\(sep)M\(sep)yyyy", "dd\(sep)MM\(sep)yy", "d\(sep)M\(sep)yy"]
            for format in formats {
                formatter.dateFormat = format
                if let d = formatter.date(from: cleanDate) {
                    dateObj = d
                    break
                }
            }
            if dateObj != nil { break }
        }
        
        guard let finalDate = dateObj else { return date }
        
        formatter.locale = Locale(identifier: LanguageManager.shared.currentLanguage)
        formatter.dateFormat = "EEEE"
        let dayName = formatter.string(from: finalDate).capitalized
        return "\(date) (\(dayName))"
    }
}
