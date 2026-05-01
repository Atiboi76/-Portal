import SwiftUI
import SafariServices

struct CourseDetailView: View {
    let course: Course
    @State private var documents: [CourseDocument] = []
    @State private var isLoading = true
    @State private var errorMessage: String? = nil
    @State private var safariUrl: IdentifiableURL? = nil
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        ZStack {
            GlassBackground()
            
            if isLoading {
                VStack {
                    ProgressView()
                    Text(lang.s("docs_loading"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else if let error = errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text(error)
                        .multilineTextAlignment(.center)
                    GlassPrimaryButton(
                        title: lang.s("docs_retry"),
                        systemImage: "arrow.clockwise",
                        action: { fetchDocuments() }
                    )
                }
                .padding()
            } else if documents.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text(lang.s("docs_not_found"))
                        .foregroundColor(.secondary)
                }
            } else {
                List {
                    Section(header: Text(lang.s("docs_section_header"))) {
                        ForEach(documents) { doc in
                            DocumentRowView(document: doc) {
                                if let url = URL(string: doc.downloadLink) {
                                    safariUrl = IdentifiableURL(url: url)
                                }
                            }
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle(course.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            fetchDocuments()
        }
        .sheet(item: $safariUrl) { url in
            SafariView(url: url.value)
        }
    }
    
    private func fetchDocuments() {
        guard let path = course.detailsPath else {
            self.isLoading = false
            self.errorMessage = lang.s("docs_error_no_path")
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        ScraperService.shared.fetchCourseDocuments(detailsPath: path) { result in
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success(let docs):
                    self.documents = docs
                case .failure(let error):
                    self.errorMessage = "Dokümanlar alınırken hata oluştu: \(error.localizedDescription)"
                }
            }
        }
    }
}

struct DocumentRowView: View {
    let document: CourseDocument
    let onAction: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconForExtension(document.fileExtension))
                .font(.title2)
                .foregroundColor(colorForExtension(document.fileExtension))
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(document.title)
                    .font(.body)
                    .lineLimit(2)
                
                HStack(spacing: 6) {
                    Text(document.fileExtension.uppercased())
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(colorForExtension(document.fileExtension).opacity(0.1))
                        .foregroundColor(colorForExtension(document.fileExtension))
                        .cornerRadius(4)
                    
                    if let size = document.size {
                        Text(size)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .foregroundColor(.secondary)
                            .cornerRadius(4)
                    }
                }
            }
            
            Spacer()
            
            Button(action: onAction) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.title2)
                    .foregroundColor(Theme.cuGreen)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.vertical, 4)
    }
    
    private func iconForExtension(_ ext: String) -> String {
        switch ext.lowercased() {
        case "pdf": return "doc.richtext"
        case "doc", "docx": return "doc.text"
        case "xls", "xlsx": return "doc.plaintext"
        case "ppt", "pptx": return "doc.append"
        case "zip", "rar": return "doc.zipper"
        case "jpg", "jpeg", "png": return "photo"
        default: return "doc"
        }
    }
    
    private func colorForExtension(_ ext: String) -> Color {
        switch ext.lowercased() {
        case "pdf": return .red
        case "doc", "docx": return .blue
        case "xls", "xlsx": return .green
        case "ppt", "pptx": return .orange
        case "zip", "rar": return .purple
        default: return Theme.cuGreen
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        return SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let value: URL

    init(url: URL) {
        self.value = url
    }
}
