import SwiftUI
import Combine

class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    
    @Published var currentLanguage: String {
        didSet {
            UserDefaults.standard.set(currentLanguage, forKey: "app_language")
        }
    }
    
    private init() {
        self.currentLanguage = UserDefaults.standard.string(forKey: "app_language") ?? "tr"
    }
    
    var isEnglish: Bool {
        currentLanguage == "en"
    }
    
    func toggleLanguage() {
        withAnimation {
            currentLanguage = (currentLanguage == "en") ? "tr" : "en"
        }
    }
    
    func s(_ key: String) -> String {
        return localizedStrings[key]?[currentLanguage] ?? key
    }
    
    // String Mappings
    private let localizedStrings: [String: [String: String]] = [
        // Login
        "login_university_name": ["tr": "Çukurova Üniversitesi", "en": "Cukurova University"],
        "login_system_name": ["tr": "Öğrenci Bilgi Sistemi", "en": "Student Information System"],
        "login_student_id_placeholder": ["tr": "Öğrenci Numarası", "en": "Student ID"],
        "login_password_placeholder": ["tr": "Parola", "en": "Password"],
        "login_remember_me": ["tr": "Beni Hatırla", "en": "Remember Me"],
        "login_button": ["tr": "Giriş Yap", "en": "Login"],
        "login_forgot_password": ["tr": "Şifremi Unuttum", "en": "Forgot Password"],
        "login_error_credentials": ["tr": "Hatalı öğrenci numarası veya parola.", "en": "Invalid student ID or password."],
        "login_error_generic": ["tr": "Giriş yapılırken bir sorun oluştu. Lütfen bağlantınızı kontrol edin.", "en": "An error occurred during login. Please check your connection."],
        
        // Tabs
        "tab_portal": ["tr": "Portal", "en": "Portal"],
        "tab_program": ["tr": "Program", "en": "Schedule"],
        "tab_attendance": ["tr": "Devamsızlık", "en": "Attendance"],
        "tab_transcript": ["tr": "Transkript", "en": "Transcript"],
        "tab_food": ["tr": "Yemekhane", "en": "Cafeteria"],
        "tab_map": ["tr": "Harita", "en": "Map"],
        
        // Dashboard
        "dashboard_loading_student": ["tr": "Öğrenci Bilgileri Yükleniyor...", "en": "Loading Student Info..."],
        "dashboard_my_courses": ["tr": "Derslerim", "en": "My Courses"],
        "dashboard_semester": ["tr": "Dönem", "en": "Semester"],
        "dashboard_loading_semester": ["tr": "Dönem verileri yükleniyor...", "en": "Loading semester data..."],
        "dashboard_no_courses": ["tr": "Bu dönemde ders bulunamadı.", "en": "No courses found for this semester."],
        "dashboard_title": ["tr": "Öğrenci Portalı", "en": "Student Portal"],
        "dashboard_vize": ["tr": "Vize", "en": "Midterm"],
        "dashboard_final": ["tr": "Final", "en": "Final"],
        "dashboard_harf": ["tr": "Harf", "en": "Grade"],
        "dashboard_toplam": ["tr": "Toplam", "en": "Total"],
        "dashboard_net": ["tr": "net", "en": "net"],
        "dashboard_documents": ["tr": "Ders Dokümanları", "en": "Course Documents"],
        "dashboard_fill_survey": ["tr": "Anketi Doldur", "en": "Fill Survey"],
        "dashboard_logout": ["tr": "Çıkış Yap", "en": "Log Out"],
        "grade_change_title": ["tr": "Yeni not açıklandı", "en": "New grade posted"],
        "grade_background_notification_title": ["tr": "Yeni not açıklandı", "en": "New grade posted"],
        "prediction_title": ["tr": "Başarı Tahmini", "en": "Success Estimate"],
        "prediction_target_score": ["tr": "Hedef başarı puanı", "en": "Target total score"],
        "prediction_result_title": ["tr": "Gereken final", "en": "Required final"],
        "prediction_required_final": ["tr": "Finalden en az %@ almalısınız.", "en": "You need at least %@ on the final."],
        "prediction_required_over_100": ["tr": "Bu hedef için finalden %@ gerekir; 100 üstü olduğu için mümkün görünmüyor.", "en": "This target requires %@ on the final, which is above 100."],
        "prediction_already_enough": ["tr": "Mevcut katkılar hedef için yeterli görünüyor.", "en": "Your current contributions already meet this target."],
        "prediction_current_known": ["tr": "Final dışındaki bilinen toplam katkı: %@", "en": "Known contribution before final: %@"],
        "prediction_not_enough_data": ["tr": "Bu ders için katkı oranı hesaplanacak yeterli not verisi yok.", "en": "There is not enough grade contribution data for this course."],
        "prediction_breakdown_title": ["tr": "Hesap detayı", "en": "Calculation details"],
        "prediction_known_weight": ["tr": "Bilinen ağırlık", "en": "Known weight"],
        "prediction_final_weight": ["tr": "Final ağırlığı", "en": "Final weight"],
        "prediction_hint": ["tr": "Hesaplama portalda görünen net katkılardan yapılır. Öğretim elemanı ağırlıkları değiştirirse sonuç da değişebilir.", "en": "The calculation uses the net contributions shown in the portal. If course weights change, the result may change too."],
        // Schedule
        "schedule_title": ["tr": "Ders Programı", "en": "Course Schedule"],
        "schedule_loading": ["tr": "Program yükleniyor...", "en": "Loading schedule..."],
        "schedule_no_class": ["tr": "Bugün için ders bulunmuyor.", "en": "No classes scheduled for today."],
        "day_monday": ["tr": "Pazartesi", "en": "Monday"],
        "day_tuesday": ["tr": "Salı", "en": "Tuesday"],
        "day_wednesday": ["tr": "Çarşamba", "en": "Wednesday"],
        "day_thursday": ["tr": "Perşembe", "en": "Thursday"],
        "day_friday": ["tr": "Cuma", "en": "Friday"],
        "day_saturday": ["tr": "Cumartesi", "en": "Saturday"],
        "day_sunday": ["tr": "Pazar", "en": "Sunday"],
        
        "schedule_edit_title": ["tr": "Dersi Düzenle", "en": "Edit Lesson"],
        "schedule_edit_day": ["tr": "Gün", "en": "Day"],
        "schedule_edit_start_time": ["tr": "Başlangıç Saati", "en": "Start Time"],
        "schedule_edit_end_time": ["tr": "Bitiş Saati", "en": "End Time"],
        "schedule_save": ["tr": "Değişiklikleri Kaydet", "en": "Save Changes"],
        
        // Exams
        "exam_schedule_title": ["tr": "Sınav Takvimi", "en": "Exam Schedule"],
        "exam_view_button": ["tr": "Sınav Takvimi", "en": "Exam Schedule"],
        "exam_select_pdf": ["tr": "Takvim Seç (PDF/Görüntü)", "en": "Select Schedule (PDF/Image)"],
        "exam_parsing": ["tr": "Analiz Ediliyor...", "en": "Analyzing..."],
        "exam_not_found": ["tr": "Seçilen dosyada derslerinize ait sınav bulunamadı.", "en": "No exams found for your courses in the selected file."],
        "exam_date": ["tr": "Tarih", "en": "Date"],
        "exam_time": ["tr": "Saat", "en": "Time"],
        "exam_location": ["tr": "Yer", "en": "Location"],
        "exam_type_midterm": ["tr": "Vize Sınavı", "en": "Midterm Exam"],
        "exam_type_final": ["tr": "Final Sınavı", "en": "Final Exam"],
        "exam_type_makeup": ["tr": "Bütünleme Sınavı", "en": "Make-up Exam"],
        "exam_import_success": ["tr": "Sınav takvimi başarıyla güncellendi.", "en": "Exam schedule updated successfully."],
        "exam_upload_new": ["tr": "Yeni Takvim Yükle", "en": "Upload New Schedule"],
        "exam_unmatched_title": ["tr": "Sınavı Bulunamayan Dersler", "en": "Exams Not Found"],
        "exam_unmatched_msg": ["tr": "Aşağıdaki dersleriniz için takvimde bir eşleşme bulunmadı. Lütfen manuel kontrol edin:\n\n", "en": "No match found for the following courses in the schedule. Please check manually:\n\n"],
        "exam_not_found_desc": ["tr": "Bu ders için takvimde bir sınav bilgisi tespit edilemedi.", "en": "No exam information found for this course in the schedule."],
        "exam_onboarding_title": ["tr": "Sınav Takviminizi Yükleyin", "en": "Upload Your Exam Schedule"],
        "exam_onboarding_desc": ["tr": "Üniversite tarafından paylaşılan PDF takvimini veya takvim ekran görüntüsünü seçerek derslerinizin sınav tarihlerini otomatik olarak ayıklayabilirsiniz.", "en": "You can automatically extract exam dates by selecting the PDF schedule or a screenshot of the schedule shared by the university."],
        "exam_from_photos": ["tr": "Fotoğraflardan Seç", "en": "Select from Photos"],
        "exam_from_files": ["tr": "Dosyalardan Seç", "en": "Select from Files"],
        "exam_clear_button": ["tr": "Takvimi Temizle", "en": "Clear Schedule"],
        "exam_clear_confirm_title": ["tr": "Takvimi Temizle?", "en": "Clear Schedule?"],
        "exam_clear_confirm_msg": ["tr": "Tüm sınav takvimi verileriniz silinecektir. Bu işlem geri alınamaz.", "en": "All exam schedule data will be deleted. This action cannot be undone."],
        "exam_edit_title": ["tr": "Sınav Bilgisi Düzenle", "en": "Edit Exam Info"],
        "exam_add_info": ["tr": "Bilgi Ekle", "en": "Add Info"],
        "exam_edit_info": ["tr": "Düzenle", "en": "Edit"],
        "exam_type": ["tr": "Sınav Türü", "en": "Exam Type"],
        "exam_save_success": ["tr": "Sınav bilgisi kaydedildi.", "en": "Exam information saved."],
        "exam_manual_add": ["tr": "Manuel Giriş", "en": "Manual Entry"],
        "exam_select_course": ["tr": "Ders Seçin", "en": "Select a Course"],
        "exam_notification_title": ["tr": "Sınav hatırlatıcısı", "en": "Exam reminder"],
        "exam_notification_day_before": ["tr": "%@ sınavınız yarın saat %@. Yer: %@", "en": "%@ exam is tomorrow at %@. Location: %@"],
        "exam_notification_hour_before": ["tr": "%@ sınavınız 1 saat sonra. Saat %@, yer: %@", "en": "%@ exam is in 1 hour. Time: %@, location: %@"],
        
        // Attendance
        "attendance_title": ["tr": "Devamsızlık Takibi", "en": "Attendance Tracking"],
        "attendance_hour": ["tr": "Devamsız Saat", "en": "Absent Hours"],
        "attendance_no_course": ["tr": "Ders bulunamadı. Lütfen önce Ana Ekranda (Portal) derslerinizin yüklenmesini bekleyin.", "en": "No courses found. Please wait for your courses to load on the Home Screen (Portal)."],
        "attendance_info_text": ["tr": "Ders devamsızlıklarınızı buradan manuel olarak takip edebilirsiniz. Sınır genellikle 4 veya 8 haftadır.", "en": "You can manually track your attendance here. The limit is usually 4 or 8 weeks."],
        
        // Cafeteria
        "cafeteria_title": ["tr": "Yemek Listesi", "en": "Meal Menu"],
        "cafeteria_closed": ["tr": "Bugün Yemekhane Kapalı", "en": "Cafeteria is Closed Today"],
        "cafeteria_loading": ["tr": "Yemek listesi yükleniyor...", "en": "Loading meal menu..."],
        "cafeteria_not_found": ["tr": "Yemek listesi bulunamadı.", "en": "Meal menu not found."],
        "monthly_meal_list": ["tr": "Aylık Yemek Listesi", "en": "Monthly Meal List"],
        "cu_cafeteria": ["tr": "Çukurova Üniversitesi Yemekhane", "en": "Cukurova University Cafeteria"],
        "prices": ["tr": "Ücretler", "en": "Prices"],
        "meal_prices_title": ["tr": "2025 Yemek Ücretleri", "en": "2025 Meal Prices"],
        "prices_valid_date": ["tr": "01.09.2025 tarihinden geçerli", "en": "Valid from 01.09.2025"],
        "student_price_label": ["tr": "Öğrenci yemek ücreti", "en": "Student meal price"],
        "price_table_title": ["tr": "Ücret Tablosu", "en": "Price Table"],
        "close": ["tr": "Kapat", "en": "Close"],
        "survey_loading": ["tr": "Yükleniyor...", "en": "Loading..."],
        "survey_default_title": ["tr": "Anket", "en": "Survey"],
        
        // Transcript
        "transcript_title": ["tr": "Akademik Transkript", "en": "Academic Transcript"],
        "transcript_loading": ["tr": "Transkript yükleniyor...", "en": "Loading transcript..."],
        "transcript_gpa_label": ["tr": "Genel Not Ortalaması", "en": "Cumulative GPA"],
        "transcript_not_found": ["tr": "Transkript bulunamadı veya çekilemedi.", "en": "Transcript not found or could not be loaded."],
        "transcript_total_ects": ["tr": "Top AKTS", "en": "Total ECTS"],
        
        // Course Detail / Docs
        "docs_loading": ["tr": "Dokümanlar yükleniyor...", "en": "Loading documents..."],
        "docs_retry": ["tr": "Tekrar Dene", "en": "Try Again"],
        "docs_not_found": ["tr": "Henüz yüklenmiş bir doküman bulunmuyor.", "en": "No documents uploaded yet."],
        "docs_section_header": ["tr": "Yüklenmiş Dokümanlar", "en": "Uploaded Documents"],
        "docs_error_no_path": ["tr": "Bu ders için detay linki bulunamadı.", "en": "Detail link not found for this course."],
        
        // Common
        "common_gan": ["tr": "GANO", "en": "GPA"],
        "common_akts": ["tr": "AKTS", "en": "ECTS"],
        "common_not_specified": ["tr": "Belirtilmemiş", "en": "Not Specified"]
    ]
}
