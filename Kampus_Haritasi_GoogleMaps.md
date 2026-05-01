# Çukurova Üniversitesi Kampüs Haritası - Google Maps SDK Vibe Coding Promptu

**Proje Bağlamı:**
* Hedef: Çukurova Üniversitesi interaktif kampüs haritası.
* Teknoloji: **Google Maps SDK**.
* Görünüm: Dark Mode, 3D Yükseltilmiş Binalar (isBuildingsEnabled = true).
* Tema: Yeşil-Beyaz (#1D8348), Glassmorphism bilgi kartları.

**Geliştirilecek Özellik: GeoJSON Tabanlı Bina Vurgulama**

**1. Başlangıç Görünümü (Initial View):**
* Uygulama açıldığında harita doğrudan **Çukurova Üniversitesi Genel Görünümü**ne odaklanmalı.
* Merkez Koordinat: `37.0592, 35.3595` (veya kampüs merkezi).
* Zoom Seviyesi: Kampüsün tamamını kapsayacak şekilde (yaklaşık 14-15 zoom).

**2. Veri Kaynağı ve İşleme:**
* Proje dizinindeki `buildings.json` (GeoJSON) dosyasını kullan.
* Dosyadaki her bir `Feature` için:
    * `geometry.coordinates` içindeki noktaları kullanarak bir `GMSPolygon` (veya platforma uygun Polygon objesi) oluştur.
    * **Önemli:** GeoJSON formatında koordinatlar [Boylam, Enlem] (Lng, Lat) sırasıyla gelir, bunları harita kütüphanesine uygun [Enlem, Boylam] sırasına çevir.

**3. Görsel Stil (Highlight):**
* **Fill Color:** Uygulama yeşili (#1D8348) ve %35 şeffaflık (alpha: 0.35).
* **Stroke Color:** Uygulama yeşili (#1D8348) ve %100 opaklık.
* **Stroke Width:** 1 veya 2 birim.

**4. Etkileşim ve UI:**
* Bir poligona tıklandığında:
    * `properties.name` değerini oku. Eğer boşsa "Kampüs Binası" yaz.
    * Ekranın altından (Bottom Sheet) açılan, koyu gri ve yarı saydam (blur efektli) bir kart içinde bu ismi göster.
    * Kart içinde "Yol Tarifi" butonu ekle.

**5. Teknik Detay:**
* Harita stilini (JSON Style) uygulamanın koyu temasına uygun şekilde konfigüre et.
* 3D bina görünümünü aktif tut (tilt/eğim verildiğinde binalar yükselmeli).
