import Foundation

struct TranscriptCourse: Identifiable, Codable {
    var id = UUID()
    let code: String
    let name: String
    let grade: String
    let ects: String
    let surveyPath: String? // Anketi Doldur linki varsa (örn: "/Ogrenci/Anketler/1352176")
}

struct Semester: Identifiable, Codable {
    var id = UUID()
    let name: String
    let courses: [TranscriptCourse]
    let totalEcts: String
}

struct Transcript: Codable {
    let overallGpa: String
    let semesters: [Semester]
}
