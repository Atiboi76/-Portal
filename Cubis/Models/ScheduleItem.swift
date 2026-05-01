import Foundation

struct ScheduleItem: Identifiable, Codable {
    let id: UUID
    let courseName: String
    let courseCode: String
    let room: String
    var timeBlock: String
    var day: String
    
    init(id: UUID = UUID(), courseName: String, courseCode: String, room: String, timeBlock: String, day: String) {
        self.id = id
        self.courseName = courseName
        self.courseCode = courseCode
        self.room = room
        self.timeBlock = timeBlock
        self.day = day
    }
}
