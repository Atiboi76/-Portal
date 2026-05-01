import SwiftUI
import UniformTypeIdentifiers
import PhotosUI


struct ScheduleView: View {
    @State private var items: [ScheduleItem] = []
    let days = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma"]
    @State private var selectedDay = ""
    @State private var isLoading = true
    @State private var isShowingFileImporter = false
    @State private var isShowingExamView = false
    @State private var isShowingExamOnboarding = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var examEvents: [ExamEvent] = []
    @State private var isParsingPDF = false
    @State private var showingUnmatchedAlert = false
    @State private var showingNoExamsFoundAlert = false
    @State private var unmatchedCourses: [String] = []
    @State private var editingItem: ScheduleItem? = nil
    @State private var isShowingCoursePicker = false
    @State private var manualEventToEdit: ExamEvent? = nil
    @EnvironmentObject var lang: LanguageManager
    
    private var localizedDayMap: [(key: String, label: String)] {
        [
            ("Pazartesi", lang.s("day_monday")),
            ("Salı", lang.s("day_tuesday")),
            ("Çarşamba", lang.s("day_wednesday")),
            ("Perşembe", lang.s("day_thursday")),
            ("Cuma", lang.s("day_friday"))
        ]
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                VStack {
                    // Gün Seçici (Picker)
                    Picker("Gün", selection: $selectedDay) {
                        ForEach(localizedDayMap, id: \.key) { day in
                            Text(day.label).tag(day.key)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                    
                    // Ders Listesi (Kaydırılabilir TabView)
                    TabView(selection: $selectedDay) {
                        ForEach(localizedDayMap, id: \.key) { day in
                            ScrollView {
                                VStack(spacing: 16) {
                                    let dailyItems = items.filter { $0.day == day.key }.sorted { $0.timeBlock < $1.timeBlock }
                                    
                                    if isLoading {
                                        VStack {
                                            Spacer().frame(height: 50)
                                            ProgressView(lang.s("schedule_loading"))
                                        }
                                    } else if dailyItems.isEmpty {
                                        VStack {
                                            Spacer().frame(height: 50)
                                            Image(systemName: "calendar.badge.minus")
                                                .font(.largeTitle)
                                                .foregroundColor(.secondary)
                                                .padding(.bottom, 8)
                                            Text(lang.s("schedule_no_class"))
                                                .foregroundColor(.secondary)
                                        }
                                    } else {
                                        ForEach(dailyItems) { item in
                                            ScheduleRow(item: item)
                                                .contextMenu {
                                                    Button {
                                                        editingItem = item
                                                    } label: {
                                                        Label(lang.s("schedule_edit_title"), systemImage: "pencil")
                                                    }
                                                }
                                        }
                                    }
                                }
                                .frame(maxWidth: 800)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical)
                            }
                            .refreshable {
                                await refreshAsync()
                            }
                            .tag(day.key)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .navigationTitle(lang.s("schedule_title"))
            .onAppear {
                setInitialDay()
                loadSchedule()
                loadSavedExams()
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        if examEvents.isEmpty {
                            isShowingExamOnboarding = true
                        } else {
                            isShowingExamView = true
                        }
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.magnifyingglass")
                            Text(lang.s("exam_view_button"))
                        }
                        .font(.subheadline.bold())
                    }
                }
            }
            .fileImporter(
                isPresented: $isShowingFileImporter,
                allowedContentTypes: [.pdf, .image, .png, .jpeg],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first {
                        parseExamFile(url: url)
                    }
                case .failure(let error):
                    print("Dosya seçme hatası: \(error.localizedDescription)")
                }
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                if let item = newItem {
                    handlePhotoSelection(item: item)
                }
            }
            .sheet(isPresented: $isShowingExamView) {
                ExamScheduleView(events: $examEvents) {
                    isShowingExamOnboarding = true
                }
            }
            .sheet(isPresented: $isShowingExamOnboarding) {
                ExamOnboardingView(
                    isShowingFilePicker: $isShowingFileImporter,
                    selectedPhotoItem: $selectedPhotoItem,
                    onManualAdd: {
                        isShowingCoursePicker = true
                    }
                )
            }
            .sheet(isPresented: $isShowingCoursePicker) {
                CoursePickerSheet { course in
                    manualEventToEdit = ExamEvent(
                        courseName: course.name,
                        courseCode: course.code,
                        date: "",
                        time: "",
                        location: "",
                        examType: .other,
                        isNotFound: true
                    )
                }
            }
            .sheet(item: $manualEventToEdit) { event in
                EditExamSheet(event: event) { updatedEvent in
                    examEvents.append(updatedEvent)
                    LocalDatabaseManager.shared.saveExams(examEvents)
                }
            }
            .overlay {
                if isParsingPDF {
                    ZStack {
                        Color.black.opacity(0.4).ignoresSafeArea()
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text(lang.s("exam_parsing"))
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .padding(32)
                        .background(.ultraThinMaterial)
                        .cornerRadius(20)
                    }
                }
            }
            .alert(lang.s("exam_onboarding_title"), isPresented: $showingNoExamsFoundAlert) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(lang.s("exam_not_found"))
            }
            .sheet(item: $editingItem) { item in
                EditScheduleItemSheet(item: item) { updatedItem in
                    if let index = items.firstIndex(where: { $0.id == updatedItem.id }) {
                        items[index] = updatedItem
                        LocalDatabaseManager.shared.saveSchedule(items)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private func loadSavedExams() {
        self.examEvents = LocalDatabaseManager.shared.getExams()
    }
    
    private func parseExamFile(url: URL) {
        isParsingPDF = true
        
        ScraperService.shared.fetchGrades { result in
            let courseCodes: [String]
            if case .success(let courses) = result {
                courseCodes = courses.map { $0.code }
            } else {
                courseCodes = Array(Set(items.map { $0.courseCode }))
            }
            
            OCRManager.shared.parseFile(url: url, myCourseCodes: courseCodes) { events, unmatched in
                DispatchQueue.main.async {
                    self.processParsedResults(events: events, unmatched: unmatched, gradeResult: result)
                }
            }
        }
    }
    
    private func processParsedResults(events: [ExamEvent], unmatched: [String], gradeResult: Result<[Course], Error>? = nil) {
        self.isParsingPDF = false
        
        let enrichedEvents = events.map { event in
            var newEvent = event
            if let result = gradeResult, case .success(let courses) = result {
                let normEventCode = event.courseCode.replacingOccurrences(of: " ", with: "").uppercased()
                
                if let matchedCourse = courses.first(where: { c in
                    let normC = c.code.replacingOccurrences(of: " ", with: "").uppercased()
                    let altC = self.getAltCode(normC)
                    return normC == normEventCode || altC == normEventCode
                }) {
                    let portalName = matchedCourse.name
                    let currentName = event.courseName
                    
                    newEvent = ExamEvent(
                        courseName: portalName.count > (currentName.count + 2) ? portalName : currentName,
                        courseCode: matchedCourse.code,
                        date: event.date,
                        time: event.time,
                        location: event.location,
                        examType: event.examType
                    )
                }
            }
            return newEvent
        }
        
        let notFoundEvents = unmatched.map { code in
            var name = code
            if let result = gradeResult, case .success(let courses) = result {
                if let course = courses.first(where: { $0.code.replacingOccurrences(of: " ", with: "").uppercased() == code.uppercased() }) {
                    name = course.name
                }
            }
            return ExamEvent(
                courseName: name,
                courseCode: code,
                date: "-",
                time: "-",
                location: "-",
                examType: .other,
                isNotFound: true
            )
        }
        
        let finalEvents = enrichedEvents + notFoundEvents
        
        if !finalEvents.isEmpty {
            self.examEvents = finalEvents
            LocalDatabaseManager.shared.saveExams(finalEvents)
            self.isShowingExamView = true
        } else {
            self.showingNoExamsFoundAlert = true
        }
    }
    
    private func getAltCode(_ code: String) -> String {
        let upper = code.uppercased()
        if upper.hasPrefix("OMY") {
            return upper.replacingOccurrences(of: "OMY", with: "OMZ")
        } else if upper.hasPrefix("OMZ") {
            return upper.replacingOccurrences(of: "OMZ", with: "OMY")
        }
        return ""
    }
    
    private func setInitialDay() {
        let weekday = Calendar.current.component(.weekday, from: Date())
        switch weekday {
        case 3: selectedDay = "Salı"
        case 4: selectedDay = "Çarşamba"
        case 5: selectedDay = "Perşembe"
        case 6: selectedDay = "Cuma"
        default:
            selectedDay = "Pazartesi"
        }
    }
    
    private func loadSchedule() {
        let saved = LocalDatabaseManager.shared.getSchedule()
        if !saved.isEmpty {
            self.items = saved
            WidgetDataStore.saveSchedule(saved)
            self.isLoading = false
            return
        }
        
        ScraperService.shared.fetchSchedule { result in
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success(let fetchedItems):
                    if !fetchedItems.isEmpty {
                        self.items = fetchedItems
                        LocalDatabaseManager.shared.saveSchedule(fetchedItems)
                    }
                case .failure(let error):
                    print("Program yüklenemedi: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func refreshAsync() async {
        await withCheckedContinuation { continuation in
            ScraperService.shared.fetchSchedule { result in
                DispatchQueue.main.async {
                    if case .success(let fetchedItems) = result, !fetchedItems.isEmpty {
                        self.items = fetchedItems
                        LocalDatabaseManager.shared.saveSchedule(fetchedItems)
                    }
                    continuation.resume()
                }
            }
        }
    }
    
    private func handlePhotoSelection(item: PhotosPickerItem) {
        isParsingPDF = true
        
        item.loadTransferable(type: Data.self) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let data):
                    if let imageData = data, let image = UIImage(data: imageData) {
                        ScraperService.shared.fetchGrades { gradeResult in
                            let courseCodes: [String]
                            if case .success(let courses) = gradeResult {
                                courseCodes = courses.map { $0.code }
                            } else {
                                courseCodes = Array(Set(self.items.map { $0.courseCode }))
                            }
                            
                            OCRManager.shared.parseImage(image, myCourseCodes: courseCodes) { events, unmatched in
                                DispatchQueue.main.async {
                                    self.processParsedResults(events: events, unmatched: unmatched, gradeResult: gradeResult)
                                }
                            }
                        }
                    } else {
                        self.isParsingPDF = false
                    }
                case .failure(let error):
                    print("Fotoğraf yükleme hatası: \(error)")
                    self.isParsingPDF = false
                }
            }
        }
    }
}

struct ExamOnboardingView: View {
    @Binding var isShowingFilePicker: Bool
    @Binding var selectedPhotoItem: PhotosPickerItem?
    var onManualAdd: () -> Void
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Spacer()
                
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 80))
                    .foregroundColor(Theme.cuGreen)
                    .padding()
                    .background(Theme.cuGreen.opacity(0.1))
                    .clipShape(Circle())
                
                VStack(spacing: 12) {
                    Text(lang.s("exam_onboarding_title"))
                        .font(.title2.bold())
                    
                    Text(lang.s("exam_onboarding_desc"))
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                
                VStack(spacing: 16) {
                    Button(action: {
                        dismiss()
                        isShowingFilePicker = true
                    }) {
                        HStack {
                            Image(systemName: "folder.fill")
                            Text(lang.s("exam_from_files"))
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.cuGreen)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        HStack {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text(lang.s("exam_from_photos"))
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.cuGreen.opacity(0.1))
                        .foregroundColor(Theme.cuGreen)
                        .cornerRadius(12)
                    }
                    .onChange(of: selectedPhotoItem) { _, _ in
                        dismiss()
                    }
                    
                    Button(action: {
                        dismiss()
                        onManualAdd()
                    }) {
                        HStack {
                            Image(systemName: "square.and.pencil")
                            Text(lang.s("exam_manual_add"))
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 24)
                
                Spacer()
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("close")) { dismiss() }
                }
            }
        }
    }
}

struct CoursePickerSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var lang: LanguageManager
    var onSelect: (Course) -> Void
    
    @State private var courses: [Course] = []
    
    var body: some View {
        NavigationView {
            List(courses) { course in
                Button(action: {
                    onSelect(course)
                    dismiss()
                }) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(course.name)
                            .font(.headline)
                        Text(course.code)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                .foregroundColor(.primary)
            }
            .navigationTitle(lang.s("exam_select_course"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("close")) { dismiss() }
                }
            }
            .onAppear {
                // Notları çekmiş olmalıyız, LocalDatabase'den alalım
                courses = LocalDatabaseManager.shared.getCourses()
            }
        }
    }
}

struct ScheduleRow: View {
    let item: ScheduleItem
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
            HStack(spacing: Theme.Spacing.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.timeBlock.components(separatedBy: " - ").first ?? "")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.cuGreen)

                    Text(item.timeBlock.components(separatedBy: " - ").last ?? "")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 56, alignment: .leading)

                Divider().opacity(0.7)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Text(item.courseName)
                            .font(.system(.headline, design: .rounded).weight(.semibold))
                        
                        Spacer()
                        
                        GlassPill(text: item.courseCode, tint: Theme.cuGreen)
                            .layoutPriority(1)
                    }

                    if item.room != "Belirtilmemiş" {
                        GlassPill(
                            text: item.room,
                            tint: .secondary,
                            iconSystemName: "mappin.and.ellipse"
                        )
                    }
                }

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
    }
}

#Preview {
    ScheduleView()
}

struct EditScheduleItemSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var lang: LanguageManager
    let item: ScheduleItem
    var onSave: (ScheduleItem) -> Void
    
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var day: String
    
    init(item: ScheduleItem, onSave: @escaping (ScheduleItem) -> Void) {
        self.item = item
        self.onSave = onSave
        
        // Parse current timeBlock "HH:mm - HH:mm"
        let parts = item.timeBlock.components(separatedBy: " - ")
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        
        let start = parts.first.flatMap { formatter.date(from: $0) } ?? Date()
        let end = parts.last.flatMap { formatter.date(from: $0) } ?? Date()
        
        _startTime = State(initialValue: start)
        _endTime = State(initialValue: end)
        _day = State(initialValue: item.day)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(lang.s("schedule_edit_day"))) {
                    Picker(lang.s("schedule_edit_day"), selection: $day) {
                        Text(lang.s("day_monday")).tag("Pazartesi")
                        Text(lang.s("day_tuesday")).tag("Salı")
                        Text(lang.s("day_wednesday")).tag("Çarşamba")
                        Text(lang.s("day_thursday")).tag("Perşembe")
                        Text(lang.s("day_friday")).tag("Cuma")
                    }
                    .pickerStyle(.menu)
                }
                
                Section(header: Text(lang.s("exam_time"))) {
                    DatePicker(lang.s("schedule_edit_start_time"), selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker(lang.s("schedule_edit_end_time"), selection: $endTime, displayedComponents: .hourAndMinute)
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.courseName)
                            .font(.headline)
                        Text(item.courseCode)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(lang.s("schedule_edit_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.s("close")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("schedule_save")) {
                        let formatter = DateFormatter()
                        formatter.dateFormat = "HH:mm"
                        let newTimeBlock = "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
                        
                        var newItem = item
                        newItem.day = day
                        newItem.timeBlock = newTimeBlock
                        onSave(newItem)
                        dismiss()
                    }
                    .bold()
                    .foregroundColor(Theme.cuGreen)
                }
            }
        }
    }
}
