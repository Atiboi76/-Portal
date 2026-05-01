import SwiftUI

struct AttendanceView: View {
    @State private var courses: [Course] = []
    // courseCode -> Devamsızlık Sayısı
    @State private var attendanceRecords: [String: Int] = [:]
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            ZStack {
                GlassBackground()
                
                if courses.isEmpty {
                    VStack {
                        Image(systemName: "books.vertical")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        Text(lang.s("attendance_no_course"))
                            .multilineTextAlignment(.center)
                            .padding()
                            .foregroundColor(.secondary)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            Text(lang.s("attendance_info_text"))
                                .font(.footnote)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                                .padding(.top, 8)
                            
                            ForEach(courses) { course in
                                AttendanceRow(
                                    course: course,
                                    absentHours: binding(for: course.code)
                                )
                            }
                        }
                        .frame(maxWidth: 800)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical)
                    }
                    .refreshable {
                        loadData()
                    }
                }
            }
            .navigationTitle(lang.s("attendance_title"))
            .onAppear {
                loadData()
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private func loadData() {
        self.courses = LocalDatabaseManager.shared.getCourses()
        self.attendanceRecords = LocalDatabaseManager.shared.getAttendances()
    }
    
    private func binding(for courseCode: String) -> Binding<Int> {
        return Binding(
            get: {
                self.attendanceRecords[courseCode] ?? 0
            },
            set: { newValue in
                self.attendanceRecords[courseCode] = newValue
                LocalDatabaseManager.shared.saveAttendance(for: courseCode, hours: newValue)
            }
        )
    }
}

struct AttendanceRow: View {
    let course: Course
    @Binding var absentHours: Int
    @EnvironmentObject var lang: LanguageManager
    
    // Varsayılan sınır 4 hafta.
    // Eğer bir dersin teorik saati 3 ise, genelde 4 hafta = 12 saat hak olur.
    // Şimdilik gösterim amaçlı kullanılıyor.
    let maxHours = 15 
    
    var body: some View {
        GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
            VStack(spacing: Theme.Spacing.m) {
                HStack(alignment: .top, spacing: 8) {
                    Text(course.name)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                    
                    Spacer()

                    GlassPill(text: course.code, tint: Theme.cuGreen)
                        .layoutPriority(1)
                }

                Divider().opacity(0.7)

                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(lang.s("attendance_hour"))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(absentHours)")
                                .font(.system(.title2, design: .rounded).weight(.bold))
                                .foregroundStyle(absentHours > (maxHours - 3) ? .red : Theme.cuGreen)

                            Text("/ \(maxHours)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    HStack(spacing: 14) {
                        Button {
                            if absentHours > 0 { absentHours -= 1 }
                        } label: {
                            Image(systemName: "minus")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background {
                                    Circle().fill(.red.opacity(0.85))
                                }
                        }
                        .buttonStyle(.plain)

                        Button {
                            absentHours += 1
                        } label: {
                            Image(systemName: "plus")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background {
                                    Circle().fill(Theme.cuGreen)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
    }
}

#Preview {
    AttendanceView()
}
