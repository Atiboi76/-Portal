import SwiftUI

struct EditExamSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var lang: LanguageManager
    let event: ExamEvent
    var onSave: (ExamEvent) -> Void
    
    @State private var date: Date
    @State private var time: Date
    @State private var location: String
    @State private var examType: ExamEvent.ExamType
    
    init(event: ExamEvent, onSave: @escaping (ExamEvent) -> Void) {
        self.event = event
        self.onSave = onSave
        
        // Parse date "dd.MM.yyyy"
        let df = DateFormatter()
        df.dateFormat = "dd.MM.yyyy"
        let initialDate = df.date(from: event.date) ?? Date()
        
        // Parse time "HH:mm"
        df.dateFormat = "HH:mm"
        let initialTime = df.date(from: event.time) ?? Date()
        
        _date = State(initialValue: initialDate)
        _time = State(initialValue: initialTime)
        _location = State(initialValue: event.location == "-" ? "" : event.location)
        _examType = State(initialValue: event.examType)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(lang.s("exam_type"))) {
                    Picker(lang.s("exam_type"), selection: $examType) {
                        Text(lang.s("exam_type_midterm")).tag(ExamEvent.ExamType.midterm)
                        Text(lang.s("exam_type_final")).tag(ExamEvent.ExamType.final)
                        Text(lang.s("exam_type_makeup")).tag(ExamEvent.ExamType.makeUp)
                        Text(lang.s("common_not_specified")).tag(ExamEvent.ExamType.other)
                    }
                    .pickerStyle(.menu)
                }
                
                Section(header: Text(lang.s("exam_date"))) {
                    DatePicker(lang.s("exam_date"), selection: $date, displayedComponents: .date)
                }
                
                Section(header: Text(lang.s("exam_time"))) {
                    DatePicker(lang.s("exam_time"), selection: $time, displayedComponents: .hourAndMinute)
                }
                
                Section(header: Text(lang.s("exam_location"))) {
                    TextField(lang.s("exam_location"), text: $location)
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.courseName)
                            .font(.headline)
                        Text(event.courseCode)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(lang.s("exam_edit_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.s("close")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("schedule_save")) {
                        let df = DateFormatter()
                        df.dateFormat = "dd.MM.yyyy"
                        let dateString = df.string(from: date)
                        
                        df.dateFormat = "HH:mm"
                        let timeString = df.string(from: time)
                        
                        var updatedEvent = event
                        updatedEvent.date = dateString
                        updatedEvent.time = timeString
                        updatedEvent.location = location.isEmpty ? "-" : location
                        updatedEvent.examType = examType
                        updatedEvent.isNotFound = false // Artık bulundu/düzenlendi
                        
                        onSave(updatedEvent)
                        dismiss()
                    }
                    .bold()
                    .foregroundColor(Theme.cuGreen)
                }
            }
        }
    }
}
