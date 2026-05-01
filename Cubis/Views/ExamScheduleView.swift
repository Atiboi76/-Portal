import SwiftUI

struct ExamScheduleView: View {
    @Binding var events: [ExamEvent]
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var lang: LanguageManager
    var onUploadNew: () -> Void
    @State private var showingClearAlert = false
    @State private var editingEvent: ExamEvent? = nil
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                if events.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text(lang.s("exam_not_found"))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        GlassPrimaryButton(
                            title: lang.s("exam_select_pdf"),
                            systemImage: "arrow.up.doc",
                            isLoading: false,
                            isEnabled: true,
                            action: {
                                dismiss()
                                onUploadNew()
                            }
                        )
                        .padding(.horizontal, Theme.Spacing.l)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(events) { event in
                                ExamRow(event: event) {
                                    editingEvent = event
                                }
                            }
                            
                            Button(action: {
                                dismiss()
                                onUploadNew()
                            }) {
                                GlassPill(text: lang.s("exam_upload_new"), tint: Theme.cuGreen, iconSystemName: "arrow.up.doc")
                                    .padding(.vertical, 10)
                            }
                            .padding(.top, 8)
                        }
                        .padding(.vertical)
                    }
                }
            }
            .navigationTitle(lang.s("exam_schedule_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.s("close")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) {
                        showingClearAlert = true
                    } label: {
                        Text(lang.s("exam_clear_button"))
                            .foregroundColor(.red)
                    }
                }
            }
            .alert(lang.s("exam_clear_confirm_title"), isPresented: $showingClearAlert) {
                Button(lang.s("exam_clear_button"), role: .destructive) {
                    events = []
                    LocalDatabaseManager.shared.saveExams([])
                    dismiss()
                }
                Button("İptal", role: .cancel) { }
            } message: {
                Text(lang.s("exam_clear_confirm_msg"))
            }
            .sheet(item: $editingEvent) { event in
                EditExamSheet(event: event) { updatedEvent in
                    if let index = events.firstIndex(where: { $0.id == updatedEvent.id }) {
                        events[index] = updatedEvent
                        LocalDatabaseManager.shared.saveExams(events)
                    }
                }
            }
        }
    }
}

struct ExamRow: View {
    let event: ExamEvent
    var onEdit: () -> Void
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
            VStack(alignment: .leading, spacing: 12) {
            HStack {
                // Sınav Türü Etiketi
                GlassPill(text: lang.s(event.examType.localizedKey), tint: colorForType(event.examType), iconSystemName: "seal.fill")
                
                Spacer()
                
                // Tarih
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                    Text(event.formattedDate)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            }
            
            HStack(alignment: .top, spacing: 8) {
                Text(event.courseName)
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.primary)
                
                Spacer()
                
                GlassPill(text: event.courseCode, tint: Theme.cuGreen)
                    .layoutPriority(1)
            }
            
            Divider()
            
            if event.isNotFound {
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(lang.s("exam_not_found_desc"))
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    
                    Spacer()
                    
                    Button(action: onEdit) {
                        GlassPill(text: lang.s("exam_add_info"), tint: Theme.cuGreen, iconSystemName: "square.and.pencil")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            } else {
                HStack(spacing: 20) {
                    // Saat
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lang.s("exam_time"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                            Text(event.time)
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                    
                    // Yer
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lang.s("exam_location"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "mappin.and.ellipse")
                            Text(event.location)
                        }
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    }
                    
                    Button(action: onEdit) {
                        Image(systemName: "pencil.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Theme.cuGreen.opacity(0.85))
                    }
                    
                    Spacer()
                }
            }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
    }
    
    private func colorForType(_ type: ExamEvent.ExamType) -> Color {
        switch type {
        case .midterm: return .orange
        case .final: return .red
        case .makeUp: return .purple
        case .other: return .gray
        }
    }
}
