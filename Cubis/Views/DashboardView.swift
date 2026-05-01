import SwiftUI

struct DashboardView: View {
    @State private var student: Student? = nil
    @State private var courses: [Course] = []
    @State private var isLoading = true
    @State private var semesters: [ScraperService.SemesterOption] = []
    @State private var selectedSemesterValue: String = "" // Aktif dönem value'su
    @State private var selectedSemesterLabel: String = "" // Aktif dönem etiketi
    @State private var isSemesterLoading = false
    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                if isLoading {
                    ProgressView(lang.s("dashboard_loading_student"))
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            
                            // Öğrenci Profil Kartı
                            if let st = student {
                                StudentCardView(student: st)
                            }
                            
                            // Dönem Seçici
                            HStack(alignment: .firstTextBaseline) {
                                Text(selectedSemesterLabel.isEmpty ? lang.s("dashboard_my_courses") : selectedSemesterLabel)
                                    .font(.system(.title3, design: .rounded).weight(.bold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Spacer()

                                if !semesters.isEmpty {
                                    Menu {
                                        ForEach(semesters) { semester in
                                            Button(action: { changeSemester(semester) }) {
                                                HStack {
                                                    Text(semester.label)
                                                    if semester.value == selectedSemesterValue {
                                                        Image(systemName: "checkmark")
                                                    }
                                                }
                                            }
                                        }
                                    } label: {
                                        GlassPill(text: lang.s("dashboard_semester"), tint: Theme.cuGreen, iconSystemName: "calendar")
                                    }
                                }
                            }
                            .padding(.horizontal, Theme.Spacing.l)
                            
                            // Ders Listesi
                            if isSemesterLoading {
                                ProgressView(lang.s("dashboard_loading_semester"))
                                    .padding(.top, 40)
                            } else if courses.isEmpty {
                                VStack(spacing: 12) {
                                    Image(systemName: "doc.text.magnifyingglass")
                                        .font(.system(size: 40))
                                    Text(lang.s("dashboard_no_courses"))
                                        .foregroundColor(.secondary)
                                }
                                .padding(.top, 40)
                            } else {
                                ForEach(courses) { course in
                                    CourseRowView(course: course, onRefresh: {
                                        await refreshDataAsync()
                                    })
                                }
                            }
                        }
                        .frame(maxWidth: 800)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical)
                    }
                    .refreshable {
                        await refreshDataAsync()
                    }
                }
            }
            .navigationTitle(lang.s("dashboard_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("dashboard_logout")) {
                        session.logOut()
                    }
                    .foregroundStyle(.red)
                }
            }
            .onAppear {
                fetchData()
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private func fetchData() {
        // 1. Çevrimdışı (Offline) Veriyi Yükle
        if let cachedStudent = LocalDatabaseManager.shared.getStudent() {
            self.student = cachedStudent
        }
        let cachedCourses = LocalDatabaseManager.shared.getCourses()
        if !cachedCourses.isEmpty {
            self.courses = cachedCourses
            self.isLoading = false
        }
        
        // 2. Güncel Verileri Web'ten Çek
        ScraperService.shared.fetchStudentInfo { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let data):
                    self.student = data
                    LocalDatabaseManager.shared.saveStudent(data)
                case .failure(let err):
                    print("Öğrenci verisi çekilemedi: \(err)")
                }
                
                // Dersleri çek (Kaskad)
                ScraperService.shared.fetchGrades { courseResult in
                    DispatchQueue.main.async {
                        self.isLoading = false
                        switch courseResult {
                        case .success(let cList):
                            self.courses = cList
                            LocalDatabaseManager.shared.saveCourses(cList)
                        case .failure(let cErr):
                            print("Notlar çekilemedi: \(cErr)")
                        }
                    }
                }
            }
        }
        
        // 3. Dönem listesini çek
        ScraperService.shared.fetchSemesters { result in
            DispatchQueue.main.async {
                if case .success(let list) = result {
                    self.semesters = list
                    // İlk yüklü olan (selected) dönemi seç
                    if let current = list.first(where: { $0.isSelected }) ?? list.first {
                        self.selectedSemesterValue = current.value
                        self.selectedSemesterLabel = current.label
                    }
                }
            }
        }
    }
    
    private func changeSemester(_ semester: ScraperService.SemesterOption) {
        guard semester.value != selectedSemesterValue else { return }
        
        selectedSemesterValue = semester.value
        selectedSemesterLabel = semester.label
        isSemesterLoading = true
        
        ScraperService.shared.fetchGradesForSemester(semesterValue: semester.value) { result in
            DispatchQueue.main.async {
                self.isSemesterLoading = false
                switch result {
                case .success(let cList):
                    self.courses = cList
                case .failure(let err):
                    print("Dönem verileri alınamadı: \(err)")
                    self.courses = []
                }
            }
        }
    }
    
    private func refreshDataAsync() async {
        await withCheckedContinuation { continuation in
            ScraperService.shared.fetchStudentInfo { result in
                DispatchQueue.main.async {
                    if case .success(let data) = result {
                        self.student = data
                        LocalDatabaseManager.shared.saveStudent(data)
                    }
                    
                    if self.selectedSemesterValue.isEmpty {
                        ScraperService.shared.fetchGrades { courseResult in
                            DispatchQueue.main.async {
                                if case .success(let cList) = courseResult {
                                    self.courses = cList
                                    LocalDatabaseManager.shared.saveCourses(cList)
                                }
                                continuation.resume()
                            }
                        }
                    } else {
                        ScraperService.shared.fetchGradesForSemester(semesterValue: self.selectedSemesterValue) { courseResult in
                            DispatchQueue.main.async {
                                if case .success(let cList) = courseResult {
                                    self.courses = cList
                                }
                                continuation.resume()
                            }
                        }
                    }
                }
            }
        }
    }
}

// Geçmiş dönem için ayrı kart bileşenine gerek kalmadı, tüm dönemler aynı CourseRowView'ı kullanıyor.

// Alt Görünümler (Subviews)

struct StudentCardView: View {
    let student: Student
    @State private var isShowingFullPhoto = false
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
            HStack(spacing: Theme.Spacing.m) {
                Button(action: {
                    if student.profilePhotoUrl != nil {
                        isShowingFullPhoto = true
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 62, height: 62)
                            .overlay { Circle().strokeBorder(.white.opacity(0.14), lineWidth: 1) }

                        if let photoUrl = student.profilePhotoUrl, let url = URL(string: photoUrl) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .empty:
                                    ProgressView()
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                case .failure:
                                    Image(systemName: "person.fill")
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(Theme.cuGreen)
                                @unknown default:
                                    EmptyView()
                                }
                            }
                            .frame(width: 56, height: 56)
                            .clipShape(Circle())
                        } else {
                            Image(systemName: "person.fill")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Theme.cuGreen)
                        }
                    }
                }
                .buttonStyle(.plain)
                .fullScreenCover(isPresented: $isShowingFullPhoto) {
                    FullScreenPhotoView(url: student.profilePhotoUrl)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(student.name)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Text(student.faculty)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(lang.s("common_gan"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(student.gpa)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.cuGreen)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
    }
}

struct CourseRowView: View {
    let course: Course
    let onRefresh: @Sendable () async -> Void
    @State private var activeSurvey: IdentifiableSurveyURL? = nil
    @State private var showSuccessPrediction = false
    @State private var showTotalScore = false
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
            VStack(spacing: Theme.Spacing.m) {
                HStack(alignment: .top) {
                    Button {
                        showSuccessPrediction = true
                    } label: {
                        HStack(alignment: .top, spacing: 8) {
                            Text(course.name)
                                .font(.system(.headline, design: .rounded).weight(.semibold))
                                .multilineTextAlignment(.leading)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                                .layoutPriority(1)

                            Image(systemName: "chart.bar.xaxis")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.cuGreen)
                                .frame(width: 28, height: 24)
                                .background {
                                    Capsule(style: .continuous)
                                        .fill(Theme.cuGreen.opacity(0.12))
                                        .overlay {
                                            Capsule(style: .continuous)
                                                .strokeBorder(Theme.cuGreen.opacity(0.20), lineWidth: 1)
                                        }
                                }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 8) {
                        GlassPill(text: course.code, tint: Theme.cuGreen)
                            .layoutPriority(1)

                        if let path = course.surveyPath {
                            Button(action: {
                                let fullUrl = "https://derskayit.cu.edu.tr" + path
                                if let url = URL(string: fullUrl) {
                                    activeSurvey = IdentifiableSurveyURL(url: url)
                                }
                            }) {
                                GlassPill(text: lang.s("dashboard_fill_survey"), tint: .red, iconSystemName: "doc.text.fill")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().opacity(0.7)

                HStack(alignment: .bottom) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 18) {
                            ScoreItem(title: lang.s("dashboard_vize"), score: course.midterm, contribution: course.midtermContribution)
                            ScoreItem(title: lang.s("dashboard_final"), score: course.final, contribution: course.finalContribution)

                            ForEach(course.extraGrades) { extra in
                                ScoreItem(title: extra.title, score: extra.score, contribution: extra.contribution)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    Spacer()

                    // Harf Notu ve Toplam Skor (En Sağda)
                    Button(action: {
                        if let total = course.totalScore, !total.isEmpty {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
                                showTotalScore.toggle()
                            }
                        }
                    }) {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(showTotalScore ? lang.s("dashboard_toplam") : lang.s("dashboard_harf"))
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.secondary)
                            Text(showTotalScore ? (course.totalScore ?? "-") : course.letterGrade)
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundColor(showTotalScore ? .blue : gradeColor(course.letterGrade))
                        }
                        .padding(.leading, 8)
                    }
                    .buttonStyle(.plain)
                }

                if course.detailsPath != nil {
                    NavigationLink(destination: CourseDetailView(course: course)) {
                        HStack(spacing: 10) {
                            Image(systemName: "folder.fill")
                                .font(.subheadline.weight(.semibold))
                            Text(lang.s("dashboard_documents"))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .background {
                            RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                                .fill(Theme.cuGreen.opacity(0.10))
                                .overlay {
                                    RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                                        .strokeBorder(Theme.cuGreen.opacity(0.22), lineWidth: 1)
                                }
                        }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.cuGreen)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
        .sheet(item: $activeSurvey) { survey in
            SurveySheetView(url: survey.url, onDismiss: {
                Task { await onRefresh() }
            })
        }
        .sheet(isPresented: $showSuccessPrediction) {
            CourseSuccessPredictionSheet(course: course)
        }
    }
    
    private func gradeColor(_ grade: String) -> Color {
        switch grade.uppercased() {
        case "AA", "BA", "BB", "CB", "CC": return Theme.cuGreen
        case "DC", "DD": return .orange
        case "FD", "FF", "FG", "DZ", "UB": return .red
        default: return Theme.cuGreen
        }
    }
}

struct ScoreItem: View {
    let title: String
    let score: String
    let contribution: String?
    @State private var showContribution = false
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        Button(action: {
            if contribution != nil && score != "-" && !score.isEmpty {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    showContribution.toggle()
                }
            }
        }) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack(alignment: .bottom, spacing: 2) {
                    Text(showContribution ? (contribution ?? score) : score)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(showContribution ? .blue : .primary)
                    
                    if showContribution {
                        Text(lang.s("dashboard_net"))
                            .font(.system(size: 8))
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                            .padding(.bottom, 2)
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct CourseSuccessPredictionSheet: View {
    let course: Course

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var lang: LanguageManager
    @State private var targetScore = 60.0

    private var prediction: CourseSuccessPrediction {
        CourseSuccessPrediction(course: course)
    }

    private var requiredFinal: Double? {
        prediction.requiredFinalScore(for: targetScore)
    }

    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(course.name)
                                .font(.system(.title3, design: .rounded).weight(.bold))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(course.code)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.cuGreen)
                        }

                        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                                HStack {
                                    Text(lang.s("prediction_target_score"))
                                        .font(.headline.weight(.semibold))
                                    Spacer()
                                    Text(formatScore(targetScore))
                                        .font(.system(.title3, design: .rounded).weight(.bold))
                                        .foregroundStyle(Theme.cuGreen)
                                }

                                Slider(value: $targetScore, in: 0...100, step: 1)
                                    .tint(Theme.cuGreen)

                                HStack {
                                    quickTargetButton(50)
                                    quickTargetButton(60)
                                    quickTargetButton(70)
                                    Spacer()
                                }
                            }
                        }

                        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                                Text(lang.s("prediction_result_title"))
                                    .font(.headline.weight(.semibold))

                                if let requiredFinal {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(requiredFinalMessage(requiredFinal))
                                            .font(.system(.title3, design: .rounded).weight(.bold))
                                            .foregroundStyle(resultColor(requiredFinal))
                                            .fixedSize(horizontal: false, vertical: true)

                                        Text(lang.s("prediction_current_known").replacingOccurrences(of: "%@", with: formatScore(prediction.knownContribution)))
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                } else {
                                    Text(lang.s("prediction_not_enough_data"))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }

                        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                                Text(lang.s("prediction_breakdown_title"))
                                    .font(.headline.weight(.semibold))

                                ForEach(prediction.items) { item in
                                    PredictionBreakdownRow(item: item)
                                }

                                Divider().opacity(0.7)

                                PredictionSummaryRow(
                                    title: lang.s("prediction_known_weight"),
                                    value: "%\(formatScore(prediction.knownWeight))"
                                )

                                if let finalWeight = prediction.finalWeight {
                                    PredictionSummaryRow(
                                        title: lang.s("prediction_final_weight"),
                                        value: "%\(formatScore(finalWeight))"
                                    )
                                }
                            }
                        }

                        Text(lang.s("prediction_hint"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(Theme.Spacing.l)
                    .frame(maxWidth: 760, alignment: .leading)
                }
            }
            .navigationTitle(lang.s("prediction_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.s("close")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private func quickTargetButton(_ score: Double) -> some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                targetScore = score
            }
        } label: {
            GlassPill(text: formatScore(score), tint: targetScore == score ? Theme.cuGreen : .secondary)
        }
        .buttonStyle(.plain)
    }

    private func requiredFinalMessage(_ requiredFinal: Double) -> String {
        if requiredFinal <= 0 {
            return lang.s("prediction_already_enough")
        }

        if requiredFinal > 100 {
            return lang.s("prediction_required_over_100").replacingOccurrences(of: "%@", with: formatScore(requiredFinal))
        }

        return lang.s("prediction_required_final").replacingOccurrences(of: "%@", with: formatScore(requiredFinal))
    }

    private func resultColor(_ requiredFinal: Double) -> Color {
        if requiredFinal <= 0 { return Theme.cuGreen }
        if requiredFinal <= 60 { return Theme.cuGreen }
        if requiredFinal <= 100 { return .orange }
        return .red
    }
}

struct PredictionBreakdownRow: View {
    let item: CourseSuccessPrediction.Item

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                Text("\(formatScore(item.score)) x %\(formatScore(item.weight))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(formatScore(item.contribution))
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.cuGreen)
        }
    }
}

struct PredictionSummaryRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.primary)
        }
    }
}

struct CourseSuccessPrediction {
    struct Item: Identifiable {
        let id = UUID()
        let title: String
        let score: Double
        let contribution: Double
        let weight: Double
    }

    let items: [Item]
    let knownContribution: Double
    let knownWeight: Double
    let finalWeight: Double?

    init(course: Course) {
        var parsedItems: [Item] = []

        if let item = Self.item(title: "Vize", score: course.midterm, contribution: course.midtermContribution) {
            parsedItems.append(item)
        }

        for extra in course.extraGrades {
            if let item = Self.item(title: extra.title, score: extra.score, contribution: extra.contribution) {
                parsedItems.append(item)
            }
        }

        let finalItem = Self.item(title: "Final", score: course.final, contribution: course.finalContribution)
        let calculatedKnownWeight = parsedItems.reduce(0) { $0 + $1.weight }
        let calculatedFinalWeight = finalItem?.weight ?? {
            let remaining = 100 - calculatedKnownWeight
            return remaining > 0 ? remaining : nil
        }()

        self.items = parsedItems
        self.knownContribution = parsedItems.reduce(0) { $0 + $1.contribution }
        self.knownWeight = calculatedKnownWeight
        self.finalWeight = calculatedFinalWeight
    }

    func requiredFinalScore(for targetScore: Double) -> Double? {
        guard let finalWeight, finalWeight > 0 else { return nil }
        return ((targetScore - knownContribution) / finalWeight) * 100
    }

    private static func item(title: String, score: String, contribution: String?) -> Item? {
        guard let scoreValue = parseNumber(score),
              scoreValue > 0,
              let contributionValue = parseNumber(contribution),
              contributionValue >= 0 else {
            return nil
        }

        let weight = contributionValue / scoreValue * 100
        guard weight > 0, weight <= 100 else { return nil }

        return Item(title: title, score: scoreValue, contribution: contributionValue, weight: weight)
    }
}

private func parseNumber(_ value: String?) -> Double? {
    guard var value else { return nil }
    value = value
        .replacingOccurrences(of: ",", with: ".")
        .replacingOccurrences(of: "%", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)

    guard !value.isEmpty, value != "-" else { return nil }
    return Double(value)
}

private func formatScore(_ value: Double) -> String {
    let rounded = (value * 10).rounded() / 10
    if rounded.truncatingRemainder(dividingBy: 1) == 0 {
        return String(Int(rounded))
    }
    return String(format: "%.1f", rounded).replacingOccurrences(of: ".", with: ",")
}

#Preview {
    DashboardView()
}

struct FullScreenPhotoView: View {
    let url: String?
    @Environment(\.dismiss) var dismiss
    @State private var offset: CGSize = .zero
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if let photoUrl = url, let urlObj = URL(string: photoUrl) {
                    AsyncImage(url: urlObj) { phase in
                        switch phase {
                        case .empty:
                            ProgressView()
                                .tint(.white)
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .offset(y: offset.height)
                                .gesture(
                                    DragGesture()
                                        .onChanged { gesture in
                                            if gesture.translation.height > 0 {
                                                offset = gesture.translation
                                            }
                                        }
                                        .onEnded { gesture in
                                            if gesture.translation.height > 100 {
                                                dismiss()
                                            } else {
                                                withAnimation(.spring()) {
                                                    offset = .zero
                                                }
                                            }
                                        }
                                )
                        case .failure:
                            Image(systemName: "person.fill")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .foregroundColor(.gray)
                                .padding(100)
                        @unknown default:
                            EmptyView()
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
            }
        }
    }
}
