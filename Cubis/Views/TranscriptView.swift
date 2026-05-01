import SwiftUI

struct TranscriptView: View {
    @State private var transcript: Transcript? = nil
    @State private var isLoading = true
    @State private var expandedSemesterNames: Set<String> = []
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                if isLoading {
                    ProgressView(lang.s("transcript_loading"))
                } else if let tr = transcript {
                    ScrollView {
                        VStack(spacing: 20) {
                            
                            // GANO Kartı
                            GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                                HStack(alignment: .center) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(lang.s("transcript_gpa_label"))
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                        Text(tr.overallGpa)
                                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                                            .foregroundStyle(Theme.cuGreen)
                                    }
                                    Spacer()
                                    ZStack {
                                        Circle()
                                            .fill(Theme.cuGreen.opacity(0.12))
                                            .frame(width: 54, height: 54)
                                        Image(systemName: "graduationcap.fill")
                                            .font(.title2.weight(.semibold))
                                            .foregroundStyle(Theme.cuGreen)
                                    }
                                }
                            }
                            .padding(.horizontal, Theme.Spacing.l)
                            
                            // Dönemler (Akordeon)
                            ForEach(tr.semesters) { semester in
                                SemesterCard(
                                    semester: semester,
                                    isExpanded: expandedSemesterNames.contains(semester.name),
                                    onToggle: {
                                        withAnimation(.spring()) {
                                            if expandedSemesterNames.contains(semester.name) {
                                                expandedSemesterNames.remove(semester.name)
                                            } else {
                                                expandedSemesterNames.insert(semester.name)
                                            }
                                        }
                                    },
                                    onSurveyCompleted: {
                                        refreshData()
                                    }
                                )
                            }
                        }
                        .frame(maxWidth: 800)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical)
                    }
                    .refreshable {
                        await refreshDataAsync()
                    }
                } else {
                    Text(lang.s("transcript_not_found"))
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle(lang.s("transcript_title"))
            .onAppear {
                loadData()
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private func loadData() {
        ScraperService.shared.fetchTranscript { result in
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success(let data):
                    self.transcript = data
                case .failure(let error):
                    print("Transkript hatası: \(error)")
                }
            }
        }
    }
    
    private func refreshData() {
        ScraperService.shared.fetchTranscript { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let data):
                    self.transcript = data
                case .failure(let error):
                    print("Transkript yenileme hatası: \(error)")
                }
            }
        }
    }
    
    private func refreshDataAsync() async {
        await withCheckedContinuation { continuation in
            ScraperService.shared.fetchTranscript { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let data):
                        self.transcript = data
                    case .failure(let error):
                        print("Transkript yenileme hatası: \(error)")
                    }
                    continuation.resume()
                }
            }
        }
    }
}

// Dönem Kartı (Akordeon Bileşeni)
struct SemesterCard: View {
    let semester: Semester
    let isExpanded: Bool
    let onToggle: () -> Void
    var onSurveyCompleted: (() -> Void)?
    
    @State private var activeSurvey: IdentifiableSurveyURL? = nil
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        VStack(spacing: 0) {
            // Başlık Çubuğu
            Button(action: onToggle) {
                HStack {
                    Text(semester.name)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    GlassPill(
                        text: "\(lang.s("transcript_total_ects")): \(semester.totalEcts)",
                        tint: Theme.cuGreen,
                        iconSystemName: "sum"
                    )
                    .padding(.trailing, 8)
                    
                    Image(systemName: "chevron.down")
                        .foregroundColor(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, Theme.Spacing.m)
            }
            
            // Dersler Listesi
            if isExpanded {
                Divider()
                VStack(spacing: 0) {
                    ForEach(semester.courses) { course in
                        TranscriptCourseRow(course: course) { path in
                            let fullUrl = "https://derskayit.cu.edu.tr" + path
                            if let url = URL(string: fullUrl) {
                                activeSurvey = IdentifiableSurveyURL(url: url)
                            }
                        }
                        if course.id != semester.courses.last?.id {
                            Divider().padding(.leading)
                        }
                    }
                }
                .background(.ultraThinMaterial.opacity(0.35))
            }
        }
        .background {
            RoundedRectangle(cornerRadius: Theme.CornerRadius.l, style: .continuous)
                .fill(.thinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.CornerRadius.l, style: .continuous)
                        .strokeBorder(.white.opacity(0.16), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.10), radius: 18, x: 0, y: 10)
        }
        .padding(.horizontal, Theme.Spacing.l)
        .sheet(item: $activeSurvey) { survey in
            SurveySheetView(url: survey.url, onDismiss: {
                onSurveyCompleted?()
            })
        }
    }
}

// Sheet'e URL'yi güvenli taşımak için wrapper
struct IdentifiableSurveyURL: Identifiable {
    let id = UUID()
    let url: URL
}

// Tekil Ders Satırı
struct TranscriptCourseRow: View {
    let course: TranscriptCourse
    var onSurveyTap: ((String) -> Void)?
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(course.name)
                    .font(.body)
                    .lineLimit(2)
                Text(course.code)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if let path = course.surveyPath {
                // Anketi Doldur Butonu
                Button(action: {
                    onSurveyTap?(path)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text.fill")
                            .font(.caption2)
                        Text(lang.s("dashboard_fill_survey"))
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                // Normal Not Gösterimi
                VStack(alignment: .trailing, spacing: 2) {
                    Text(course.grade)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(colorForGrade(course.grade))
                    
                    Text(course.ects + " " + lang.s("common_akts"))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
    }
    
    private func colorForGrade(_ grade: String) -> Color {
        switch grade.uppercased() {
        case "AA", "BA", "BB", "CB", "CC":
            return Theme.cuGreen
        case "DC", "DD":
            return .orange
        case "FD", "FF", "FG":
            return .red
        default:
            return .primary
        }
    }
}

#Preview {
    TranscriptView()
}
