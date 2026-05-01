import Foundation

struct CourseDocument: Identifiable, Codable {
    var id = UUID()
    let title: String
    let downloadLink: String
    let week: String?
    let size: String?
    
    var fileName: String {
        return (downloadLink as NSString).lastPathComponent
    }
    
    var fileExtension: String {
        return (downloadLink as NSString).pathExtension.lowercased()
    }
}
