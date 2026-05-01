import Foundation
import SwiftUI
import Vision
import PDFKit

class OCRManager {
    static let shared = OCRManager()
    
    private init() {}
    
    struct TextBlock {
        let text: String
        let minX: CGFloat
        let minY: CGFloat
        let maxY: CGFloat
    }
    
    /// Görüntüyü doğrudan analiz ederek sınavları ayıklar.
    func parseImage(_ image: UIImage, myCourseCodes: [String], completion: @escaping ([ExamEvent], [String]) -> Void) {
        processImage(image, myCourseCodes: myCourseCodes, completion: completion)
    }
    
    /// Görüntü veya PDF dosyasını analiz ederek sınavları ayıklar.
    func parseFile(url: URL, myCourseCodes: [String], completion: @escaping ([ExamEvent], [String]) -> Void) {
        let isPDF = url.pathExtension.lowercased() == "pdf"
        
        guard url.startAccessingSecurityScopedResource() else {
            completion([], [])
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        if isPDF {
            parsePDF(url: url, myCourseCodes: myCourseCodes, completion: completion)
        } else {
            if let image = UIImage(contentsOfFile: url.path) {
                processImage(image, myCourseCodes: myCourseCodes, completion: completion)
            } else {
                completion([], [])
            }
        }
    }
    
    private func parsePDF(url: URL, myCourseCodes: [String], completion: @escaping ([ExamEvent], [String]) -> Void) {
        guard let document = PDFDocument(url: url) else {
            completion([], [])
            return
        }
        
        var allEvents: [ExamEvent] = []
        let group = DispatchGroup()
        
        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            
            let pageRect = page.bounds(for: .mediaBox)
            let renderer = UIGraphicsImageRenderer(size: pageRect.size)
            let image = renderer.image { ctx in
                UIColor.white.set()
                ctx.fill(pageRect)
                ctx.cgContext.translateBy(x: 0, y: pageRect.size.height)
                ctx.cgContext.scaleBy(x: 1, y: -1)
                page.draw(with: .mediaBox, to: ctx.cgContext)
            }
            
            group.enter()
            processImage(image, myCourseCodes: myCourseCodes) { events, _ in
                allEvents.append(contentsOf: events)
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            let foundCodes = Set(allEvents.map { $0.courseCode.replacingOccurrences(of: " ", with: "").uppercased() })
            let unmatched = myCourseCodes.filter { code in
                let norm = code.replacingOccurrences(of: " ", with: "").uppercased()
                let alt = self.getAlternativePrefixCode(norm)
                return !foundCodes.contains(norm) && !foundCodes.contains(alt)
            }
            completion(allEvents, unmatched)
        }
    }
    
    private func processImage(_ image: UIImage, myCourseCodes: [String], completion: @escaping ([ExamEvent], [String]) -> Void) {
        guard let cgImage = image.cgImage else {
            completion([], [])
            return
        }
        
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNRecognizeTextRequest { request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation], error == nil else {
                completion([], [])
                return
            }
            
            let (events, unmatched) = self.analyzeTextObservations(observations, myCourseCodes: myCourseCodes)
            completion(events, unmatched)
        }
        
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["tr-TR", "en-US"]
        
        do {
            try requestHandler.perform([request])
        } catch {
            completion([], [])
        }
    }
    
    private func analyzeTextObservations(_ observations: [VNRecognizedTextObservation], myCourseCodes: [String]) -> ([ExamEvent], [String]) {
        let blocks = observations.compactMap { obs -> TextBlock? in
            guard let candidate = obs.topCandidates(1).first else { return nil }
            return TextBlock(
                text: candidate.string,
                minX: obs.boundingBox.minX,
                minY: obs.boundingBox.minY,
                maxY: obs.boundingBox.maxY
            )
        }
        
        // 1. Tüm tarihleri haritala
        let datePattern = #"\d{1,2}[\.\/-]\d{1,2}[\.\/-]\d{2,4}"#
        var dateMap: [(y: CGFloat, date: String)] = []
        for block in blocks {
            if let range = block.text.range(of: datePattern, options: .regularExpression) {
                dateMap.append((y: (block.minY + block.maxY) / 2, date: String(block.text[range])))
            }
        }
        
        let sortedBlocks = blocks.sorted { 
            if abs($0.minY - $1.minY) < 0.007 {
                return $0.minX < $1.minX
            }
            return $0.minY > $1.minY
        }
        
        var foundEvents: [ExamEvent] = []
        let timePattern = #"(?<!\d)(0[0-9]|1[0-9]|2[0-3])[:\.][0-5][0-9](?!\d)"#
        
        for (_, block) in sortedBlocks.enumerated() {
            for code in myCourseCodes {
                let normTarget = code.replacingOccurrences(of: " ", with: "").lowercased()
                let altTarget = getAlternativePrefixCode(normTarget).lowercased()
                
                let normalizedText = block.text.replacingOccurrences(of: " ", with: "").lowercased()
                
                // Orijinal veya alternatif prefix eşleşmesi
                if normalizedText.contains(normTarget) || (!altTarget.isEmpty && normalizedText.contains(altTarget)) {
                    // Dikey olarak en yakın tarihi bul (Centering desteği için)
                    let blockCenterY = (block.minY + block.maxY) / 2
                    let sessionDate = dateMap.min(by: { abs($0.y - blockCenterY) < abs($1.y - blockCenterY) })?.date ?? "-"
                    
                    let sameRowBlocks = sortedBlocks.filter { abs($0.minY - block.minY) < 0.015 }
                    let rightSideBlocks = sameRowBlocks.filter { $0.minX > block.minX - 0.05 }
                    
                    var time = "-"
                    for b in rightSideBlocks {
                        if let range = b.text.range(of: timePattern, options: .regularExpression) {
                            time = String(b.text[range])
                            break
                        }
                    }
                    
                    var type: ExamEvent.ExamType = .midterm
                    let allTextInRow = sameRowBlocks.map { $0.text }.joined(separator: " ").lowercased()
                    if allTextInRow.contains("final") || allTextInRow.contains("yıl sonu") || allTextInRow.contains("genel") {
                        type = .final
                    } else if allTextInRow.contains("bütünleme") || allTextInRow.contains("büt") {
                        type = .makeUp
                    }
                    
                    // Yer Bilgisi (Konumsal Sütun Odaklı: X ~ 0.58 - 0.88 arası)
                    var locationBlocks: [String] = []
                    for b in rightSideBlocks {
                        let bt = b.text.lowercased()
                        // Salon sütunu: X 0.58 - 0.88 arası (Ders adından hemen sonra, saatten önce)
                        if b.minX > 0.58 && b.minX < 0.88 &&
                           !bt.contains(time.lowercased()) && 
                           !bt.contains(sessionDate.lowercased()) &&
                           bt.count > 1 {
                            locationBlocks.append(b.text)
                        }
                    }
                    
                    var location = locationBlocks.joined(separator: ", ")
                    let noise = ["OTURUM", "SINAVI", "DERSİ", "KODU", "TARİHİ", "SAATİ", "YERİ", "BİNA", "PROG"]
                    for word in noise {
                        location = location.replacingOccurrences(of: word, with: "", options: .caseInsensitive)
                    }
                    location = location.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: ":|_-()[]")).trimmingCharacters(in: .whitespaces)
                    
                    if location.isEmpty { location = "-" }
                    
                    // PDF'ten okunan ders adını temizle
                    var cleanName = block.text
                    // 1. Ders kodunu sil
                    let codeRegex = #"[A-Z]{3}\s?\d{3}"#
                    if let codeRange = cleanName.range(of: codeRegex, options: .regularExpression) {
                        cleanName.removeSubrange(codeRange)
                    }
                    
                    // 2. Akademik ünvanlardan sonrasını tamamen sil (Regex ile)
                    let instructorHeaderPattern = #"\b(PROF|DOÇ|DR|ARŞ|ÖĞR|GÖR|ÜYESİ)\b.*$"#
                    if let instructorRange = cleanName.range(of: instructorHeaderPattern, options: [.regularExpression, .caseInsensitive]) {
                        cleanName.removeSubrange(instructorRange)
                    }
                    
                    cleanName = cleanName.replacingOccurrences(of: "  ", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
                    cleanName = cleanName.trimmingCharacters(in: CharacterSet(charactersIn: ":|_-()[]"))
                    
                    let event = ExamEvent(
                        courseName: cleanName.isEmpty ? code : cleanName,
                        courseCode: code,
                        date: sessionDate,
                        time: time,
                        location: location,
                        examType: type
                    )
                    
                    if !foundEvents.contains(where: { $0.courseCode == event.courseCode && $0.date == event.date }) {
                        foundEvents.append(event)
                    }
                    break
                }
            }
        }
        
        let foundCodesFlattened = Set(foundEvents.map { $0.courseCode.replacingOccurrences(of: " ", with: "").uppercased() })
        let unmatched = myCourseCodes.filter { code in
            let norm = code.replacingOccurrences(of: " ", with: "").uppercased()
            let alt = self.getAlternativePrefixCode(norm)
            return !foundCodesFlattened.contains(norm) && (alt.isEmpty || !foundCodesFlattened.contains(alt))
        }
        
        return (foundEvents, unmatched)
    }
    
    private func getAlternativePrefixCode(_ code: String) -> String {
        let upper = code.uppercased()
        if upper.hasPrefix("OMY") {
            return upper.replacingOccurrences(of: "OMY", with: "OMZ")
        } else if upper.hasPrefix("OMZ") {
            return upper.replacingOccurrences(of: "OMZ", with: "OMY")
        }
        return ""
    }
}
