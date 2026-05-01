import Foundation

struct Student: Codable {
    let name: String
    let studentId: String
    let faculty: String
    let department: String
    let gpa: String // Genel Not Ortalaması
    let profilePhotoUrl: String? // Profil fotoğrafı URL'si
}
