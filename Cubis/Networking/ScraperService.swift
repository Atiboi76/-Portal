import Foundation
import SwiftSoup
import Alamofire

class ScraperService {
    static let shared = ScraperService()
    
    // Üniversitenin iç (dashboard) rotaları
    private let dashboardUrl = "https://derskayit.cu.edu.tr"
    private let gradesUrl = "https://derskayit.cu.edu.tr/Ogrenci/SecilenDersler"
    
    // MARK: - Dashboard & Öğrenci Bilgilerini Çekme
    func fetchStudentInfo(completion: @escaping (Result<Student, Error>) -> Void) {
        
        // Login sonrası SessionId saklandığı için doğrudan GET isteği atabiliyoruz.
        SessionManager.shared.session.request(dashboardUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                do {
                    let document = try SwiftSoup.parse(html)
                    
                    // ÖNEMLİ: Gerçek sitenin HTML yapısına göre 'select' parametreleri güncellenmiştir.
                    // ASP.NET MasterPage prefixlerini atlamak için ismin sonu "lblX" ile biten hedefler alındı. ($= CSS Suffix selector)
                    let nameField = try document.select("span[id$=lblAdSoyad]").text()
                    let name = nameField.isEmpty ? "Öğrenci" : nameField.replacingOccurrences(of: "\n", with: " ")
                    
                    let studentIdField = try document.select("span[id$=lblOgrenciNo]").text()
                    let studentId = studentIdField.isEmpty ? "-" : studentIdField
                    
                    let facultyField = try document.select("span[id$=lblBirim]").text()
                    let faculty = facultyField.isEmpty ? "-" : facultyField
                    
                    let gpaField = try document.select("span[id$=lblOrtalama]").text()
                    let gpa = gpaField.isEmpty ? "-" : gpaField
                    
                    let photoPath = try document.select("img[id$=imgOgrenciFoto]").attr("src")
                    let profilePhotoUrl = photoPath.isEmpty ? nil : photoPath
                    
                    let student = Student(name: name, studentId: studentId, faculty: faculty, department: faculty, gpa: gpa, profilePhotoUrl: profilePhotoUrl)
                    completion(.success(student))
                    
                } catch {
                    completion(.failure(error))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Not Listesini Kazıma
    func fetchGrades(completion: @escaping (Result<[Course], Error>) -> Void) {
        SessionManager.shared.session.request(gradesUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                let courses = self.parseGradesHtml(html)
                completion(.success(courses))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Dönem Listesini Çek
    struct SemesterOption: Identifiable {
        let id = UUID()
        let value: String  // "2025_1"
        let label: String  // "2025-2026 Güz"
        let isSelected: Bool
    }
    
    func fetchSemesters(completion: @escaping (Result<[SemesterOption], Error>) -> Void) {
        SessionManager.shared.session.request(gradesUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                do {
                    let document = try SwiftSoup.parse(html)
                    let selectEl = try document.select("select[id$=ddlYilDonem]").first()
                    var semesters: [SemesterOption] = []
                    
                    if let options = try selectEl?.select("option") {
                        for option in options {
                            let value = try option.attr("value")
                            let label = try option.text()
                            let isSelected = option.hasAttr("selected")
                            semesters.append(SemesterOption(value: value, label: label, isSelected: isSelected))
                        }
                    }
                    
                    completion(.success(semesters))
                } catch {
                    completion(.failure(error))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Belirli Bir Dönemin Notlarını Çek (ASP.NET PostBack)
    func fetchGradesForSemester(semesterValue: String, completion: @escaping (Result<[Course], Error>) -> Void) {
        // Önce sayfayı GET ile al, __VIEWSTATE vs. değerlerini çek
        SessionManager.shared.session.request(gradesUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                do {
                    let document = try SwiftSoup.parse(html)
                    
                    // ASP.NET gizli form alanlarını çek
                    let viewState = try document.select("input[name=__VIEWSTATE]").attr("value")
                    let viewStateGenerator = try document.select("input[name=__VIEWSTATEGENERATOR]").attr("value")
                    let eventValidation = try document.select("input[name=__EVENTVALIDATION]").attr("value")
                    
                    // PostBack parametreleri
                    let parameters: [String: String] = [
                        "__EVENTTARGET": "ctl00$ctl00$ContentPlaceHolderOrtaAlan$ContentPlaceHolderIcerik$dersBilgileri$ddlYilDonem",
                        "__EVENTARGUMENT": "",
                        "__VIEWSTATE": viewState,
                        "__VIEWSTATEGENERATOR": viewStateGenerator,
                        "__EVENTVALIDATION": eventValidation,
                        "ctl00$ctl00$ContentPlaceHolderOrtaAlan$ContentPlaceHolderIcerik$dersBilgileri$ddlYilDonem": semesterValue
                    ]
                    
                    // POST isteği gönder
                    SessionManager.shared.session.request(
                        self.gradesUrl,
                        method: .post,
                        parameters: parameters,
                        encoder: URLEncodedFormParameterEncoder.default
                    ).responseString { postResponse in
                        switch postResponse.result {
                        case .success(let postHtml):
                            let courses = self.parseGradesHtml(postHtml)
                            completion(.success(courses))
                        case .failure(let error):
                            completion(.failure(error))
                        }
                    }
                    
                } catch {
                    completion(.failure(error))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Not HTML'sini Parse Et (Ortak)
    private func parseGradesHtml(_ html: String) -> [Course] {
        do {
            let document = try SwiftSoup.parse(html)
            var courses: [Course] = []
            
            let items = try document.select("div.item")
            
            for item in items {
                let headerText = try item.select("th.baslik-yariyil h5").text()
                let parts = headerText.components(separatedBy: "-")
                let code = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let name = parts.last?.trimmingCharacters(in: .whitespacesAndNewlines) ?? headerText
                
                let creditText = try item.select("td:contains(Kredi)").text()
                    .replacingOccurrences(of: "Kredi", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                
                var midterm = "-"
                var final = "-"
                var makeUp = "-"
                var midtermContribution: String? = nil
                var finalContribution: String? = nil
                var totalScore: String? = nil
                var letter = "-"
                var surveyPath: String? = nil
                var extraGrades: [ExtraGrade] = []
                
                let innerRows = try item.select("table table tbody tr")
                for row in innerRows {
                    let cols = try row.select("td")
                    let rowText = try row.text()
                    
                    if rowText.contains("1. Ara Sınav") && cols.count >= 3 {
                        midterm = try cols.get(2).text().trimmingCharacters(in: .whitespacesAndNewlines)
                        if cols.count >= 4 {
                            midtermContribution = try cols.get(3).text().trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                    }
                    else if rowText.contains("Yıl Sonu Sınavı") && cols.count >= 3 {
                        final = try cols.get(2).text().trimmingCharacters(in: .whitespacesAndNewlines)
                        if cols.count >= 4 {
                            finalContribution = try cols.get(3).text().trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                    }
                    else if rowText.contains("Bütünleme") && cols.count >= 2 {
                        let score = try row.select("hy").text().trimmingCharacters(in: .whitespacesAndNewlines)
                        makeUp = score.isEmpty ? "-" : score
                        
                        var contribution: String? = nil
                        // Eğer en az 3 sütun varsa, sonuncusu katkı payıdır.
                        if cols.count >= 3 {
                            contribution = try cols.last()?.text().trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                        
                        extraGrades.append(ExtraGrade(title: "Büt", score: makeUp, contribution: contribution))
                    }
                    else if (rowText.contains("Performans") || rowText.contains("Uygulama") || rowText.contains("Ödev")) && !rowText.contains("Ara Sınav") {
                        let hyText = try row.select("hy").text().trimmingCharacters(in: .whitespacesAndNewlines)
                        let score = hyText.isEmpty ? "-" : hyText
                        
                        let rawTitle = try row.select("td.text-left").first()?.text() ?? "Ek Not"
                        let title = self.shortenGradeTitle(rawTitle)
                        
                        var contribution: String? = nil
                        if cols.count >= 3 {
                            contribution = try cols.last()?.text().trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                        
                        extraGrades.append(ExtraGrade(title: title, score: score, contribution: contribution))
                    }
                    else if try row.select("th").text().contains("Başarı Notu") {
                        if (cols.count > 0) {
                            // Anket linki kontrolü
                            let cell = cols.get(0)
                            let link = try cell.select("a[href*=Anketler]").first()
                            if let surveyLink = link {
                                surveyPath = try surveyLink.attr("href")
                                letter = "Anketi Doldur"
                            } else {
                                letter = try cell.text()
                            }
                            
                            // Toplam Başarı Notu Değerini Çek (Genellikle 2. td hücresi)
                            if cols.count >= 2 {
                                totalScore = try cols.get(1).text().trimmingCharacters(in: .whitespacesAndNewlines)
                            }
                        }
                    }
                }
                
                // "Anket" metinlerini not alanlarından temizle
                if midterm.lowercased().contains("anket") { midterm = "-" }
                if final.lowercased().contains("anket") { final = "-" }
                if makeUp.lowercased().contains("anket") { makeUp = "-" }
                
                if midterm.isEmpty { midterm = "-" }
                if final.isEmpty { final = "-" }
                if letter.isEmpty { letter = "-" }
                
                let detailsLink = try item.select("a[href*=DersDetaylari]").first()
                let detailsPath = try detailsLink?.attr("href")
                
                let course = Course(
                    code: code,
                    name: name,
                    credit: creditText.isEmpty ? "-" : creditText,
                    midterm: midterm,
                    final: final,
                    makeUp: makeUp,
                    letterGrade: letter,
                    surveyPath: surveyPath,
                    detailsPath: detailsPath,
                    midtermContribution: midtermContribution,
                    finalContribution: finalContribution,
                    totalScore: totalScore,
                    extraGrades: extraGrades
                )
                courses.append(course)
            }
            
            return courses
        } catch {
            return []
        }
    }
    
    // MARK: - Ders Programı Çekme
    struct EventJSON: Codable {
        let id: Int
        let title: String
        let start: String
        let end: String?
    }
    
    func fetchSchedule(completion: @escaping (Result<[ScheduleItem], Error>) -> Void) {
        let scheduleUrl = "https://derskayit.cu.edu.tr/Ogrenci/DersProgrami"
        
        SessionManager.shared.session.request(scheduleUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                // Regex veya split ile JSON dizisine ulaşma:
                let firstSplit = html.components(separatedBy: "var etkinlikler=")
                if firstSplit.count > 1 {
                    let secondSplit = firstSplit[1].components(separatedBy: "];")
                    if let rawJsonStr = secondSplit.first {
                        let jsonStr = rawJsonStr + "]"
                        
                        guard let data = jsonStr.data(using: .utf8) else {
                            completion(.success([]))
                            return
                        }
                        
                        do {
                            let events = try JSONDecoder().decode([EventJSON].self, from: data)
                            var items: [ScheduleItem] = []
                            
                            let altFormatter = DateFormatter()
                            altFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
                            altFormatter.locale = Locale(identifier: "tr_TR")
                            let calendar = Calendar.current
                            
                            for event in events {
                                let parts = event.title.components(separatedBy: "<br>")
                                var courseCode = ""
                                var courseName = ""
                                var room = "Belirtilmemiş"
                                
                                if let firstPart = parts.first {
                                    let cleanFirst = firstPart.replacingOccurrences(of: "📚", with: "").trimmingCharacters(in: .whitespaces)
                                    let splitTitle = cleanFirst.components(separatedBy: " - ")
                                    courseCode = splitTitle.first?.trimmingCharacters(in: .whitespaces) ?? ""
                                    courseName = splitTitle.dropFirst().joined(separator: " - ").trimmingCharacters(in: .whitespaces)
                                }
                                
                                if parts.count >= 3 {
                                    let rawRoom = parts[2]
                                    if rawRoom.contains("🏢") {
                                        room = rawRoom.replacingOccurrences(of: "🏢", with: "").trimmingCharacters(in: .whitespaces)
                                    }
                                }
                                
                                var timeBlock = ""
                                var dayName = "Pazartesi"
                                
                                if let startDate = altFormatter.date(from: event.start) {
                                    let timeFormatter = DateFormatter()
                                    timeFormatter.dateFormat = "HH:mm"
                                    
                                    var endStr = ""
                                    if let eStr = event.end, let endDate = altFormatter.date(from: eStr) {
                                        endStr = timeFormatter.string(from: endDate)
                                    }
                                    
                                    timeBlock = "\(timeFormatter.string(from: startDate)) - \(endStr)"
                                    
                                    let weekday = calendar.component(.weekday, from: startDate)
                                    let trDays = ["", "Pazar", "Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi"]
                                    if weekday >= 1 && weekday <= 7 {
                                        dayName = trDays[weekday]
                                    }
                                }
                                
                                items.append(ScheduleItem(courseName: courseName, courseCode: courseCode, room: room, timeBlock: timeBlock, day: dayName))
                            }
                            
                            completion(.success(items))
                            
                        } catch {
                            // JSON çözme hatası (veya etkinlikler dizisi boşsa)
                            print("Schedule parsing error: \(error)")
                            completion(.success([]))
                        }
                    } else {
                        completion(.success([]))
                    }
                } else {
                    completion(.success([])) // Etkinlikler bulunamadı
                }
                
                case .failure(let error):
                    print("Schedule parsing error: \(error)")
                    completion(.failure(error))
                }
            }
        }
        
    // MARK: - Transkript Çekme
    func fetchTranscript(completion: @escaping (Result<Transcript, Error>) -> Void) {
        let transcriptUrl = "https://derskayit.cu.edu.tr/Ogrenci/Transkript"
        
        SessionManager.shared.session.request(transcriptUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                do {
                    let document = try SwiftSoup.parse(html)
                    let tables = try document.select("table.table-striped")
                    
                    var overallGpa = "-"
                    var semesters: [Semester] = []
                    
                    for table in tables {
                        let rows = try table.select("tr")
                        if rows.isEmpty { continue }
                        
                        let firstRowText = try rows[0].text()
                        
                        if firstRowText.contains("Genel Not Ortalaması:") {
                            let parts = firstRowText.components(separatedBy: "Genel Not Ortalaması:")
                            if parts.count > 1 {
                                overallGpa = parts[1].trimmingCharacters(in: .whitespaces)
                            }
                            continue
                        }
                        
                        if firstRowText.contains("Yarıyıl") {
                            let semesterName = firstRowText.components(separatedBy: "-").first?.trimmingCharacters(in: .whitespaces) ?? "Dönem"
                            var courses: [TranscriptCourse] = []
                            var totalEcts = "0"
                            
                            for i in 2..<rows.count {
                                let tds = try rows[i].select("td, th")
                                
                                if try rows[i].text().contains("Toplam AKTS") {
                                    if tds.count >= 2 {
                                        totalEcts = try tds.last()?.text().trimmingCharacters(in: .whitespaces) ?? "0"
                                    }
                                    continue
                                }
                                
                                if tds.count >= 4 {
                                    let code = try tds[0].text().trimmingCharacters(in: .whitespaces)
                                    let name = try tds[1].text().trimmingCharacters(in: .whitespaces)
                                    let ects = try tds[tds.count - 1].text().trimmingCharacters(in: .whitespaces)
                                    
                                    // Anket linki kontrolü: grade hücresinde <a href='/Ogrenci/Anketler/...'> var mı?
                                    let gradeCell = tds[tds.count - 2]
                                    let surveyLink = try gradeCell.select("a[href*=Anketler]").first()
                                    var surveyPath: String? = nil
                                    var grade: String
                                    
                                    if let link = surveyLink {
                                        surveyPath = try link.attr("href")
                                        grade = "Anketi Doldur"
                                    } else {
                                        grade = try gradeCell.text().trimmingCharacters(in: .whitespaces)
                                    }
                                    
                                    if !code.isEmpty && code != "Kod" {
                                        courses.append(TranscriptCourse(code: code, name: name, grade: grade, ects: ects, surveyPath: surveyPath))
                                    }
                                }
                            }
                            semesters.append(Semester(name: semesterName, courses: courses, totalEcts: totalEcts))
                        }
                    }
                    
                    let transcript = Transcript(overallGpa: overallGpa, semesters: semesters)
                    completion(.success(transcript))
                    
                } catch {
                    completion(.failure(error))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Ders Detayları ve Dokümanları Çekme
    func fetchCourseDocuments(detailsPath: String, completion: @escaping (Result<[CourseDocument], Error>) -> Void) {
        let fullUrl = "https://derskayit.cu.edu.tr" + detailsPath
        
        SessionManager.shared.session.request(fullUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                do {
                    let document = try SwiftSoup.parse(html)
                    var documents: [CourseDocument] = []
                    
                    // "Yüklenmiş Dokümanlar" tablosunu bul
                    // Genellikle tablo içindeki <a> etiketleri indirme linkleridir.
                    // Kullanıcı örneği: <a href="http://abs.cu.edu.tr/Dokumanlar/..." data-toggle="tooltip" title="İndir" class="btn ..."><i class="icon-download"></i></a>
                    
                    let rows = try document.select("table tbody tr")
                    for row in rows {
                        let downloadBtn = try row.select("a[href*=abs.cu.edu.tr/Dokumanlar]").first()
                        if let btn = downloadBtn {
                            let link = try btn.attr("href")
                            let tds = try row.select("td")
                            
                            // HTML yapısından sütun bazlı veri çekme
                            // 0: İndir, 1: Hafta, 2: Açıklama, 3: Ekleyen, 4: Tür, 5: Tarih, 6: Boyut
                            
                            var week: String? = nil
                            var title = ""
                            var size: String? = nil
                            
                            if tds.count >= 7 {
                                let weekVal = try tds.get(1).text().trimmingCharacters(in: .whitespacesAndNewlines)
                                if !weekVal.isEmpty {
                                    week = "Hafta " + weekVal
                                }
                                
                                let descVal = try tds.get(2).text().trimmingCharacters(in: .whitespacesAndNewlines)
                                title = descVal
                                
                                let sizeVal = try tds.get(6).text().trimmingCharacters(in: .whitespacesAndNewlines)
                                if sizeVal.contains("MB") || sizeVal.contains("KB") {
                                    size = sizeVal
                                }
                            }
                            
                            let urlFileName = (link as NSString).lastPathComponent.removingPercentEncoding ?? (link as NSString).lastPathComponent
                            
                            // Başlık mantığını kullanıcı isteğine göre güncelle
                            if title.isEmpty || title.lowercased() == "pdf" {
                                if let w = week {
                                    // "Hafta 1" gibi bir isim oluştur
                                    title = w
                                } else {
                                    title = urlFileName
                                }
                            }
                            
                            documents.append(CourseDocument(title: title, downloadLink: link, week: week, size: size))
                        }
                    }
                    
                    completion(.success(documents))
                } catch {
                    completion(.failure(error))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    private func shortenGradeTitle(_ title: String) -> String {
        var result = title
        if result.contains("Bütünleme") { return "Büt" }
        
        result = result.replacingOccurrences(of: "Performans Görevi", with: "Perf.", options: [.caseInsensitive])
        result = result.replacingOccurrences(of: "Uygulama", with: "Uyg.", options: [.caseInsensitive])
        result = result.replacingOccurrences(of: "Ödev", with: "Ödev", options: [.caseInsensitive])
        
        // Gereksiz boşlukları ve parantezleri temizle
        result = result.replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: "")
        result = result.replacingOccurrences(of: "  ", with: " ")
        
        return result.trimmingCharacters(in: .whitespaces)
    }
}
