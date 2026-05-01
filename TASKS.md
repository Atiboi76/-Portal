# TASKS.md

Cubis Android portunun takip listesi. Bu dosya yapılacak işleri küçük, doğrulanabilir adımlara böler. Her adım tamamlandığında işaretlenmeli ve gerekiyorsa `AGENTS.md` kalıcı kararlarla güncellenmelidir.

## Durum Anahtarı

- `[x]` Tamamlandı ve doğrulandı.
- `[ ]` Yapılacak.
- `[~]` Devam ediyor veya kısmen tamamlandı.

## 0. Proje Kurulumu

- [x] Android Studio ile `android/` altında Android proje oluştur.
- [x] Kotlin, Jetpack Compose, Material 3 başlangıç projesini çalıştır.
- [x] Kök `.gitignore` dosyasına Android build/cache/local dosyalarını ekle.
- [x] Gradle configuration cache ve build cache aç.
- [x] `AGENTS.md` dosyasını Android portu için yaşayan proje hafızası haline getir.
- [x] `./gradlew assembleDebug` ile Android build doğrula.
- [x] `./gradlew testDebugUnitTest` ile unit test görevini doğrula.
- [x] `./gradlew lintDebug` ile lint görevini doğrula.

## 1. Login Ve Session Temeli

- [x] Compose login ekranını oluştur.
- [x] Login ekranını `AuthViewModel` ve `AuthUiState` ile state tabanlı hale getir.
- [x] `PortalAuthService` oluştur.
- [x] OkHttp ve Jsoup bağımlılıklarını ekle.
- [x] `INTERNET` iznini ekle.
- [x] ASP.NET hidden field parsing ekle: `__VIEWSTATE`, `__VIEWSTATEGENERATOR`, `__EVENTVALIDATION`.
- [x] Portal login POST isteğini ekle.
- [x] Cookie yönetimini domain-aware in-memory cookie jar ile başlat.
- [x] `derskayit.cu.edu.tr` üzerinden session doğrulama ekle.
- [x] Gerçek portal hesabıyla login'in simulator üzerinde çalıştığını doğrula.
- [x] Login sonrası dashboard GNO alanını `span[id$=lblOrtalama]` selector'ından doldur.
- [ ] Login başarısızlığı mesajlarını gerçek portal cevaplarına göre iyileştir.
- [x] Oturum açıldıktan sonra login formu yerine dashboard ekranına geç.
- [x] Logout akışı ekle ve cookie temizlemeyi doğrula.

## 2. Güvenli Kimlik Bilgisi Saklama

- [x] Android Keystore/EncryptedSharedPreferences veya eşdeğer güvenli storage seçimini netleştir.
- [x] `rememberMe` açıkken öğrenci numarası ve şifreyi güvenli storage'a kaydet.
- [x] `rememberMe` kapalıyken şifre kaydetme ve mevcut kaydı sil.
- [x] Uygulama açılışında kayıtlı kimlik bilgileriyle session restore dene.
- [x] Logout sırasında credential, cookie ve session state temizle.
- [x] Güvenli storage kararını `AGENTS.md` dosyasına yaz.

## 3. Dashboard Ve Öğrenci Özeti

- [ ] iOS `ScraperService` içinden dashboard/student parsing davranışını incele.
- [ ] Android `Student` modelini dashboard ihtiyaçlarına göre genişlet.
- [ ] Başarılı login sonrası öğrenci adı, numara, fakülte, bölüm ve GNO özetini göster.
- [ ] Loading, hata ve offline/cache durumları için UI state tasarla.
- [x] Dashboard ekranı için Compose preview ekle.
- [x] Dashboard özelliklerini bölümlü seçiciyle ayır.

## 4. Yerel Cache Temeli

- [ ] Room mu yoksa ilk aşamada daha küçük bir cache katmanı mı kullanılacağına karar ver.
- [ ] Sensitive academic data için yedekleme ve temizleme kurallarını doğrula.
- [ ] Öğrenci verisi için user-scoped cache anahtarlarını tasarla.
- [ ] Logout cleanup kapsamını Android tarafında uygula.

## 5. Notlar Özelliği

- [ ] iOS grade model ve parser davranışını incele.
- [x] Android grade modellerini oluştur.
- [x] Not listesini portaldan çek.
- [x] Dashboard üzerinde ilk not kartlarını göster.
- [x] Ders kartlarını vize/final dışındaki performans, uygulama, ödev ve bütünleme kalemlerine adapte et.
- [x] Dönem seçimi için semester listesini çek.
- [x] Seçilen dönem için ASP.NET postback ile notları yeniden yükle.
- [x] Notları local cache'e yaz.
- [x] Foreground grade refresh ve değişiklik karşılaştırmasını ekle.
- [x] In-app grade change banner tasarla.

## 6. Arka Plan Not Kontrolü

- [x] WorkManager bağımlılığını ekle.
- [x] Saved credential varsa background grade refresh worker oluştur.
- [x] Android 13+ notification permission akışını ekle.
- [x] Notification channel oluştur.
- [x] Grade değişikliği için local notification gönder.
- [x] WorkManager'ın opportunistic çalıştığını dokümante et.

## 7. Sınavlar

- [x] iOS exam parser davranışını incele.
- [x] Android `ExamEvent` modelini oluştur.
- [x] Sınavları local cache'e yaz.
- [x] Dashboard üzerinde sınav listesi ve manuel sınav ekleme/düzenleme/silme akışını oluştur.
- [x] PDF/görüntüden sınav takvimi içe aktarma stratejisini Android için seç.
- [x] OCR/manual match sonucu bulunamayan dersleri manuel tamamlama akışını iOS ile eşleştir.
- [x] Sınav local notification scheduling ekle.
- [ ] Notification permission denied/authorized/first-run durumlarını test et.

## 8. Ders Programı

- [x] iOS schedule parser davranışını incele.
- [x] Android schedule modellerini oluştur.
- [x] Haftalık ders programı ekranını Compose ile oluştur.
- [x] Portal schedule verisini çek ve parse et.
- [x] Cache/offline davranışını ekle.

## 9. Transkript, Devamsızlık, Yemekhane, Harita

- [x] Transkript model/parser/UI portu.
- [x] Devamsızlık model/parser/UI portu.
- [x] Yemekhane data source ve UI portu.
- [x] Kampüs haritası verilerini Android tarafında kullanma stratejisi.
- [~] Harita ekranı için platform/library kararını ver.

## 10. Test Ve Kalite

- [x] `PortalAuthService` parsing fonksiyonlarını test edilebilir parçalara ayır.
- [x] Hidden field parser için unit test ekle.
- [x] Session validation parser için unit test ekle.
- [ ] AuthViewModel state transition testleri ekle.
- [ ] Login UI için temel Compose testleri ekle.
- [ ] Her büyük özellikten sonra `assembleDebug`, `testDebugUnitTest`, `lintDebug` çalıştır.

## Sonraki Adım

Bir sonraki oturum için önerilen küçük hedef:

1. Android Studio'da app'i çalıştır.
2. `Beni hatırla` açıkken giriş yap.
3. Notları getirerek ders listesini yükle.
4. Dashboard'da PDF için `PDF dosyasından sınavları yükle`, ekran görüntüsü için `Galeriden ekran görüntüsü yükle` butonunu dene.
5. OCR sonrası eşleşen sınavların ve eşleşmeyen ders placeholder'larının listede göründüğünü doğrula.
6. Android 13+ cihazda sınav kaydı/içe aktarma sonrası notification izni ve hatırlatıcı davranışını doğrula.
7. Dashboard'da `Ders programını getir` butonunu dene; günlere göre ders kartlarının ve cache mesajının doğru göründüğünü doğrula.
8. Dashboard'da `Transkripti getir` butonunu dene; GANO kartı ve dönem akordeonlarının doğru göründüğünü doğrula.
9. Dashboard'da `Yemek listesini getir` butonunu dene; yemek kartları ve ücretlerin doğru göründüğünü doğrula.
10. Notlar yüklendikten sonra `Devamsızlık` bölümünde artı/eksi butonlarını dene; çıkış/giriş sonrası saatlerin geri geldiğini doğrula.
11. `Kampüs Haritası` bölümünde bina aramayı ve `Yol tarifi al` butonunu dene.
12. Bottom Navigation'da Portal, Devamsızlık, Program, Transkript ve Harita sekmelerini gez; Program içinde ders programı ve sınav takvimi birlikte görünmeli.
13. Sonraki geliştirme için Google Maps SDK/API key ile gerçek harita katmanını bağla veya gerçek BottomNavigation yapısına geç.

## Son Çalışma Notları

- 2026-04-30: `TASKS.md` oluşturuldu.
- 2026-04-30: Dashboard ve logout kodu eklendi.
- 2026-04-30: `./gradlew --no-daemon :app:compileDebugKotlin` başarılı.
- 2026-04-30: Android Studio'da duplicate `androidx.activity.ktx.R` hatası görüldü.
- 2026-04-30: Gereksiz `androidx.lifecycle:lifecycle-runtime-ktx` dependency'si kaldırıldı; `./gradlew --no-daemon clean` sonrası `./gradlew --no-daemon assembleDebug` başarılı.
- 2026-04-30: Gradle komutları aynı anda çalıştırıldığında Kotlin/lint cache uyarıları oluşabiliyor. Android Gradle komutlarını sırayla çalıştır.
- 2026-04-30: Android Keystore tabanlı `SecureCredentialStore` eklendi. `rememberMe` açıkken credential kaydediliyor; kapalıyken ve logout sırasında temizleniyor; app açılışında kayıtlı credential ile session restore deneniyor.
- 2026-04-30: `./gradlew --no-daemon assembleDebug`, `./gradlew --no-daemon testDebugUnitTest`, `./gradlew --no-daemon lintDebug` başarılı.
- 2026-04-30: İlk Android notlar dilimi eklendi: `Course`, `ExtraGrade`, varsayılan not sayfası fetch/parser ve dashboard'da not kartları. Dönem seçimi ve cache henüz yok.
- 2026-04-30: Android tasarımını iOS görüntüsüne eşitle (CU Yeşili, Nunito, Minimal Material 3)
- 2026-04-30: Karanlık ve Aydınlık mod desteği ekle
- 2026-04-30: Android not kartları iOS yaklaşımına yaklaştırıldı: vize, dinamik `extraGrades`, final ve harf notu esnek gösteriliyor; katkı oranları varsa skor altında gösteriliyor.
- 2026-04-30: `./gradlew --no-daemon assembleDebug`, `./gradlew --no-daemon testDebugUnitTest`, `./gradlew --no-daemon lintDebug` başarılı.
- 2026-04-30: Android notlar için dönem seçimi eklendi. `ddlYilDonem` seçenekleri parse ediliyor; seçim değişince iOS ile aynı ASP.NET postback event target kullanılarak dönem notları yükleniyor.
- 2026-04-30: Android Studio `Failed file name validation ... ic_launcher_background 2.xml` hatası verdi. Sorun sadece `android/app/build/intermediates` içindeki bozuk kopya resource çıktılarıydı; `./gradlew --no-daemon clean` ardından `./gradlew --no-daemon assembleDebug` başarılı.
- 2026-04-30: Android not cache'i eklendi. `GradeCacheStore`, dersleri ve dönem listesini öğrenci+dönem bazlı SharedPreferences JSON payload olarak saklıyor; app açılışında son dönem cache'i gösteriliyor, fetch başarılı olunca güncelleniyor, logout cache'i temizliyor.
- 2026-04-30: `./gradlew --no-daemon assembleDebug`, `./gradlew --no-daemon testDebugUnitTest`, `./gradlew --no-daemon lintDebug` başarılı.
- 2026-04-30: Android foreground grade change detection eklendi. Cache'teki eski notlarla yeni portal yanıtı karşılaştırılıyor; anlamlı değişiklik varsa dashboard'da `Yeni not değişikliği` kartı gösteriliyor.
- 2026-04-30: `./gradlew --no-daemon assembleDebug`, `./gradlew --no-daemon testDebugUnitTest`, `./gradlew --no-daemon lintDebug` başarılı.
- 2026-04-30: Mola verildi. Sonraki oturumun ana hedefi WorkManager + notification altyapısıyla background grade refresh başlatmak.
- 2026-04-30: WorkManager tabanlı background grade refresh eklendi. Kullanıcı dashboard'dan açıyor; Android 13+ notification izni bu noktada isteniyor; worker kayıtlı credential ile login olup son cache dönemini kontrol ediyor, değişiklik varsa local notification gönderiyor.
- 2026-04-30: `./gradlew --no-daemon assembleDebug`, `./gradlew --no-daemon testDebugUnitTest`, `./gradlew --no-daemon lintDebug` başarılı.
- 2026-04-30: Gradle configuration cache ve build cache açıldı. `assembleDebug`, `testDebugUnitTest`, `lintDebug` ilk koşudan sonra configuration cache'i yeniden kullanıyor ve up-to-date durumda yaklaşık 2 saniyede tamamlanıyor.
- 2026-04-30: Sınavlar özelliğinin iOS tarafında portaldan değil PDF/görüntü OCR + manuel tamamlama akışıyla çalıştığı doğrulandı. Android ilk dilimde `ExamEvent`, `ExamCacheStore`, dashboard sınav listesi ve manuel ekle/düzenle/sil/temizle akışı eklendi.
- 2026-04-30: Sınavlar ilk dilimi için `./gradlew --no-daemon assembleDebug`, `./gradlew --no-daemon testDebugUnitTest`, `./gradlew --no-daemon lintDebug` başarılı. Son UI taşma rötuşundan sonra `assembleDebug` ve `lintDebug` tekrar başarılı.
- 2026-04-30: Sınav hatırlatıcıları eklendi. `ExamReminderScheduler` sınavdan 1 gün önce ve 1 saat önce `ExamReminderWorker` işleri planlıyor; `ExamNotificationManager` Android 13+ notification iznini kontrol ederek yerel bildirim gönderiyor. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android sınav içe aktarma eklendi. Dashboard'daki `PDF/görüntüden sınavları yükle` butonu Android dosya seçiciyi açıyor; PDF'ler `PdfRenderer` ile sayfa görseline çevriliyor, PDF/görüntü OCR'ı ML Kit Text Recognition ile yapılıyor ve sonuç `ExamImportParser` ile mevcut ders kodlarına eşleştiriliyor. Bulunan sınavlar kaydediliyor, bulunamayan dersler için manuel tamamlanacak placeholder oluşturuluyor. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android sınav içe aktarma UI'ı iki girişe ayrıldı: `PDF dosyasından sınavları yükle` Android doküman seçiciyi, `Galeriden ekran görüntüsü yükle` Android Photo Picker'ı açıyor. İki yol da aynı OCR/parser hattına bağlanıyor. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android ders programı dilimi eklendi. `ScheduleItem`, `ScheduleParser`, `ScheduleCacheStore`, `PortalAuthService.fetchSchedule()`, dashboard ders programı kartları ve cache restore eklendi. Parser, iOS ile aynı `var etkinlikler=[...]` script verisini okuyor. JVM unit testlerde Android `org.json` mock sorunu yaşamamak için `testImplementation(libs.json)` eklendi. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android transkript dilimi eklendi. `Transcript`, `TranscriptParser`, `TranscriptCacheStore`, `PortalAuthService.fetchTranscript()`, dashboard GANO kartı ve dönem akordeonları eklendi. Parser, iOS ile aynı `table.table-striped` davranışını izliyor; anket linkli not hücrelerini `Anketi Doldur` olarak işaretliyor. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android yemekhane dilimi eklendi. `CafeteriaService` `https://yemekhane.cu.edu.tr` sayfasını Windows-1254 öncelikli decode ediyor; `CafeteriaParser` aylık yemek listesini ve `table.table-bordered` ücret satırlarını parse ediyor; `CafeteriaCacheStore` public menüyü cache'liyor; dashboard'a yemek kartları ve ücret özeti eklendi. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android manuel devamsızlık takibi eklendi. `AttendanceStore`, ders kodu başına devamsız saatini öğrenci-scoped SharedPreferences JSON olarak saklıyor; dashboard'da notlar yüklendikten sonra ders bazlı artı/eksi sayaçları gösteriliyor; logout temizliyor. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Android kampüs haritası temeli eklendi. `buildings.json` Android assets'e kopyalandı; `CampusMapParser` GeoJSON Polygon/MultiPolygon dış halkalarını [lng, lat] -> [lat, lng] çeviriyor; dashboard'da bina arama kartları ve Android `geo:` intent ile yol tarifi açma eklendi. Google Maps SDK/API key gerektiren gerçek harita katmanı sonraki dilim olarak kaldı. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Dashboard tek uzun akıştan bölümlü seçiciye çevrildi. Notlar, Devamsızlık, Program, Sınavlar, Transkript, Yemekhane ve Harita aynı ViewModel state'ini kullanıyor ama yalnızca seçilen bölüm render ediliyor. Gerçek BottomNavigation/NavHost yapısı sonraki ürünleştirme işi olarak kaldı. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- 2026-05-01: Portal HTML parsing kalite işi yapıldı. `PortalHtmlParser`, `PortalAuthService` içinden hidden field, student/session, grade ve semester parsing'i ayırdı. Hidden field, student suffix selector ve semester parser unit testleri eklendi. `assembleDebug`, `testDebugUnitTest`, `lintDebug` başarılı.
- [x] Android kullanım akışını iOS ile eşitle
    - [x] Yemekhane'yi login ekranına taşı
    - [x] Sınav takvimini ders programının altına yerleştir
    - [x] Dashboard sekmelerini iOS tab'lerine göre düzenle (Bottom Navigation)
- [x] Android tasarımını iOS görüntüsüne eşitle (CU Yeşili, Nunito, Minimal Material 3)
- [x] Karanlık ve Aydınlık mod desteği ekle
- 2026-05-01: Android tasarım sistemi yenilendi. CU Yeşili (#218B47) birincil renk yapıldı, Nunito font entegrasyonu tamamlandı, Material 3 tabanlı premium bileşenler (CubisCard, CubisPrimaryButton) eklendi ve tüm ekranlar dark/light mod uyumlu hale getirildi. `./gradlew assembleDebug` başarılı.
- 2026-05-01: Antigravity UI düzenlemesi incelendi ve küçük uyum rötuşları yapıldı. İlk bottom tab iOS ile aynı şekilde `Portal` oldu, login ekranındaki Yemekhane girişi veri yoksa otomatik fetch başlatıyor, Compose deprecation uyarıları temizlendi. `./gradlew --no-daemon assembleDebug` başarılı.
- 2026-05-01: Ekteki iOS ekran görüntülerine göre Android dashboard kompozisyonu yeniden düzenlendi. Yüzen kapsül Bottom Navigation, koyu gradyan zemin, Portal'a özel öğrenci kartı, büyük sekme başlıkları, Program gün seçici/kartları, Devamsızlık kartları, Transkript kartları ve full-screen sınav takvimi yükleme diyaloğu eklendi. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Tema ve veri yükleme acil düzeltmeleri yapıldı. Android tekrar cihazın açık/koyu tema ayarını takip ediyor; ortak arka plan açık/koyu modda ayrı ve okunabilir renkler kullanıyor; giriş/oturum geri yükleme sonrası notlar, ders programı ve transkript otomatik yükleniyor. Not kartlarında Vize ve Final sabit, ekstra not kalemleri opsiyonel; harf notuna dokununca varsa başarı notu gösteriliyor. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Not kalemlerine dokunma davranışı düzeltildi. Vize, Final ve ekstra not kalemleri katkı yüzdesi varsa ham nottan hesaplanmış katkı puanına geçiyor (`not * yüzde / 100`) ve `katkı` etiketiyle gösteriliyor; harf notuna dokunma başarı notu davranışı korunuyor. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Transkript ve Harita ekranlarındaki koyu mod okunabilirliği düzeltildi. Ortak text field metin/placeholder renkleri tema üzerinden set edildi; Transkript'te koyu modda açık yeşil vurgu ve açık yüzey metin renkleri kullanılıyor; Harita ekranına okunur başlık ve bina adı rengi eklendi. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Android dashboard ölçüleri iOS referansına yaklaştırıldı. Kart radius/padding, öğrenci avatarı, ders kartı yazıları ve floating bottom navigation yüksekliği küçültüldü. Portal'daki bildirim/yenile ikonları kaldırıldı; dönem seçici dönem başlığıyla aynı satıra alındı. Yenileme Material 3 pull-to-refresh jestine taşındı. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Android tipografi ve yerleşim hissi rafine edildi. Nunito display/headline/title ağırlıkları inceltildi, Portal başlık/öğrenci/not yazılarının kalınlığı yumuşatıldı, dönem seçici özel kırılmayan kapsül bileşene çevrildi, ders başlığı taşmaları kontrol edildi ve kart çizgileri inceltildi. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Dark Liquid Glass brief'i Android'e platform-uygun şekilde uygulandı. Karanlık mod zemini saf siyah yapıldı, yeşil/mor diffused radial accent'ler eklendi, cam kartlar daha transparan ve ince sınırlı hale getirildi, Portal header sol hizalı/inci tipografili oldu, contextual butonlar küçültüldü ve bottom navigation aktif hali geniş iOS pill yerine yeşil dairesel outline'a çevrildi. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
- 2026-05-01: Floating bottom navigation etiket taşması düzeltildi. Bar yüksekliği, ikon halkası ve label font/line-height metrikleri sabitlendi; `Devamsızlık` ve `Transkript` gibi uzun sekme adları kesilmeden sığıyor. `./gradlew --no-daemon assembleDebug` ve `lintDebug` başarılı.
