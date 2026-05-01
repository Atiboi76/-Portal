# Çukurova Üniversitesi Mobil Uygulama Projesi - Yol Haritası

## 1. Proje Amacı
`login.cu.edu.tr` portalındaki tüm fonksiyonları (not görüntüleme, ders programı, devamsızlık vb.) native bir iOS deneyimi ile kullanıcıya sunmak.

## 2. Teknik Analiz
* **Mimari:** ASP.NET Web Forms
* **Giriş Yöntemi:** HTTP POST (ViewState, EventValidation ve Cookie yönetimi ile)
* **Veri Çekme:** Web Scraping (HTML Parsing)

## 3. Yol Haritası

### Adım 1: Kimlik Doğrulama Modülü (Auth)
* **GET İsteği:** Giriş sayfasını (`Login.aspx`) ziyaret ederek `__VIEWSTATE`, `__VIEWSTATEGENERATOR` ve `__EVENTVALIDATION` değerlerini çek.
* **POST İsteği:** Kullanıcı adı, şifre ve yukarıdaki gizli alanları içeren bir POST isteği gönder.
* **Session Yönetimi:** Başarılı girişte sunucudan dönen `ASP.NET_SessionId` çerezini (cookie) yakala ve sakla.

### Adım 2: Veri Kazıma Motoru (Scraping)
* **Alt Sayfalar:** Not listesi, ders programı gibi sayfaların URL'lerini belirle.
* **Parsing:** `SwiftSoup` kütüphanesini kullanarak HTML içindeki tablo verilerini temiz JSON formatına dönüştür.

### Adım 3: Native Uygulama Geliştirme (iOS)
* **Framework:** SwiftUI kullanarak modern bir arayüz tasarla.
* **Networking:** `Alamofire` kullanarak güvenli ağ istekleri gerçekleştir.

### Adım 4: Güvenlik ve Yerel Depolama
* **Şifreleme:** Kullanıcı verilerini `Keychain` içinde sakla.
* **Önbellek:** Verileri `CoreData` ile yerel veritabanında tutarak çevrimdışı kullanım sağla.

## 4. Kritik Uyarılar
* Üniversite web sitesinin tasarımı değiştiğinde "Selector" (seçici) ayarlarının güncellenmesi gerekecektir.
* Kişisel Verilerin Korunması Kanunu (KVKK) kurallarına uygun hareket edilmelidir.
