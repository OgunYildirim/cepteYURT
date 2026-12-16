# Modül: Resmi Yurt İşlemleri (`official-services`)

- **Amaç:** Yurt müdürlüğü ile öğrenci arasındaki tüm resmi bilgi ve talep süreçlerini kayıtlı, izlenebilir ve rol/yurt izolasyonlu hale getirmek.
- **Kapsanan Alt Modüller ve Dosyalar:**
  1. **Yurt Konum & Adresler:** `dorm_locations_screen.dart` (7 yurt, kopyala, Google Maps yol tarifi, paylaş, telefon arama, en yakın durak).
  2. **Resmi Duyurular:** `announcements_screen.dart` (kategori filtresi, acil etiketi, detay ekranı).
  3. **Yemek Menüsü, Günlük Yorumlar & Talep–İstek:** `meals_screen.dart` (7 günlük takvim, kahvaltı/akşam, kalori, öğün başına 1 kez 1–5 yıldız oy, canlı *Yemekhaneden / Dışarıdan Yedim* yüzdesi, **saat pencereli günlük yemekhane yorumları**, `+1` destekli istek panosu).
     - **Günlük Yemekhane Yorum Saatleri:** Sabah kahvaltısı yorumları yalnızca **06:00–16:00**, akşam yemeği yorumları yalnızca **16:00–23:00** arasında görünür ve yoruma açıktır. **23:00–06:00** arasında tüm yorumlar gizlenir ve yoruma kapanır. Ertesi gün yeni tarihle otomatik tekrar açılır. Öğrenciler kendi yorumlarını silebilir; memur erişemez.
  4. **Arıza & Bakım + Şikayet & Öneri Biletleri:** `tickets_screens.dart` (en fazla 3 foto, arızada oda no zorunlu, yalnızca şikayette anonimlik, 4 aşamalı zaman çizelgesi, öğrenci ek notu).
  5. **Ulaşım & Ring Saatleri:** `transport_screen.dart` (hafta içi / hafta sonu, sonraki sefere kalan süre).
  6. **Kantin Fiyat Listesi:** `canteen_screen.dart` (kategorili salt-okunur liste ve son güncelleme tarihi).
  7. **Malatya Nöbetçi Eczane (Canlı):** `duty_pharmacies_screen.dart` + `lib/core/duty_pharmacy_service.dart` (sahte/demo veri kullanmaz; doğrudan resmi `https://www.malatyaeczaciodasi.org.tr/nobetci-eczaneler` ve canlı yedek `https://malatya.eczaneleri.org/` sayfalarından günlük eczane **adı, mahallesi/ilçesi & adresi, telefon numarası ve Google Maps konum bağlantısı** çeker; yurda mesafe hesabı veya Google scraping/API anahtarı kullanılmaz. Web CORS kısıtında sahte veri yerine doğrudan resmi sayfayı açma butonu gösterir).
- **Veritabanı Nesneleri:** `dormitories`, `announcements`, `meals`, `meal_ratings`, `meal_attendance`, `meal_comments`, `meal_requests`, `meal_request_supports`, `tickets`, `ticket_events`, `canteen_items`, `transport_routes`, `transport_departures`, `meal_stats`, `meal_request_view`, `current_meal_comment_kind`, `ticket-photos` (private bucket).
- **Validasyon & Güvenlik:** Arızada `room_no` boş bırakılamaz ve `is_anonymous` daima `false` olur (SQL CHECK kısıtı). Öğün puanı `PRIMARY KEY (meal_id, user_id)` ile tekilleştirilir. `meal_comments` RLS’i `Europe/Istanbul` saatine göre yalnızca bugünün aktif öğününü `is_active_student()` (ve admin) için açar. Arıza fotoğrafları 1 saat geçerli imzalı URL ile açılır.
- **Test Senaryoları:** Aynı öğüne 2. yıldız oyu engellenmeli; arıza formunda oda no boşken hata verilmeli; anonim şikayet memur görünümünde ad ve oda no olmadan görünmeli.
