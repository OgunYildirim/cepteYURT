# Prompt 05 — Resmi Yurt İşlemleri Modülleri

- **Sıra:** 5 / 13
- **Bağımlılık:** `04-student-shell-home-services.md`
- **Hedef Dosyalar:** `announcements_screen.dart`, `dorm_locations_screen.dart`, `meals_screen.dart`, `tickets_screens.dart`, `transport_screen.dart`, `canteen_screen.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** içindeki 6 resmi yurt modülü ekranını geliştir. Tüm ekranlar `AsyncView`, `EmptyState`, `RefreshIndicator`, `run()` ve `toast()` kullanmalıdır.

### 1. Yurt Konum & Adresler (`dorm_locations_screen.dart`)
- Tüm 7 yurdu kart listesinde göster; kullanıcının kendi yurdunda `"Yurdum"` yeşil rozeti ve `"Kız/Erkek"` rozeti olsun.
- Her kartta tam açık adres ve 3 hızlı aksiyon butonu:
  - **Harita / Yol Tarifi** (`https://www.google.com/maps/dir/?api=1&destination={lat},{lng}`)
  - **Adresi Kopyala** (`Clipboard.setData` + `"Adres kopyalandı"`)
  - **Paylaş** (`SharePlus.instance.share`)
- Açılır `ExpansionTile` (`Ek bilgiler`): Danışma telefonu (`tel:` ile arama, null ise `"Telefon bilgisi girilmemiş"`) ve en yakın otobüs/trambüs durağı.

### 2. Resmi Duyurular (`announcements_screen.dart`)
- Kategori `ChipBar` filtresi (`Tümü` + dinamik kategoriler).
- `AnnouncementCard` (acilse kırmızı `"ACİL"` rozeti, kategori, tarih, başlık, 2 satır özet) ve opsiyonel `trailing` (memur panelinde düzenle/sil menüsü için yeniden kullanılabilir).
- `AnnouncementDetailScreen`: görsel, rozetler, tarih-saat, başlık ve `SelectableText` tam metin.

### 3. Yemek Menüsü, Puanlama ve Talep–İstek (`meals_screen.dart`)
- 2 sekme: **Menü & Puanlama** ve **Talep – İstek**.
- `weekMealsProvider(dormId)`: bugünden itibaren 7 günlük menü.
- Gün seçici (7 kutucuk), `Kahvaltı` / `Akşam Yemeği` `SegmentedButton`.
- Menü kartı: yemek maddeleri, kalori rozeti, alerjen/not.
- **Puanlama kartı:** ortalama puan + oy sayısı; 5 yıldız ikonu; `myRating != null` veya gelecek gün ise butonlar pasif (`"Her öğrenci öğün başına 1 kez oy kullanabilir."`).
- **Katılım kartı:** `"Yemekhaneden Yedim"` / `"Dışarıdan Yedim"` butonları ve canlı yüzde `LinearProgressIndicator`.
- **Talep – İstek (`MealRequestsTab`):** `staff` parametresi ile memur raporunda salt-okunur yeniden kullanılabilsin. Öğrenci 280 karaktere kadar öneri ekleyebilir, kendi önerisini silebilir, diğerlerine `+1` destek verebilir.
- **Saat Pencereli Günlük Yemekhane Yorumları (`_MealCommentsSection`):** `Menü & Puanlama` sekmesinin en altında yer alır (yalnızca öğrencilere açık). Sabah kahvaltısı yorumları **06:00–16:00**, akşam yemeği yorumları **16:00–23:00** arasında görünür ve yeni yoruma açıktır; diğer saatlerde (`23:00–06:00` veya aktif olmayan öğün/gün) yorumlar gizlenir ve yazma kapanır. Süre dolduğunda otomatik kapanır, ertesi gün yeniden açılır. Öğrenciler kendi yorumunu silebilir.
  - *Geliştiricinin Verdiği Ham Prompt (Prompt 24 bölümü):* `"yemek menüsü vardı ya oranın en altına bir de forum gibi ama yorum yazma olsun o yorumlarda sabah 6-4 arası sabah kahvaltısı için akşam 4-11 için akşam yemeği için bu saatler arasında olmalı diğer saatlerde yorumlar gözükmemeli yani amaç öğrencilerin o saatler arasındaki günlük olarak kahvaltı veya akşam yemeğine verdikleri yorumlardır yemek saati bittiğinde otomatik olarak yoruma kapalı olmalı ertesi gün yorum yapılabilir hale gelecektir."`

### 4. Arıza / Bakım & Şikayet / Öneri Biletleri (`tickets_screens.dart`)
- `TicketFormScreen(kind: 'ariza' | 'sikayet')`:
  - Arıza kategorileri: `Isınma, Sıcak Su, Elektrik, İnternet / Wi-Fi, Mobilya, Temizlik`.
  - Şikayet kategorileri: `Yemekhane, Güvenlik, Ortak Alanlar, Yönetim, Diğer`.
  - Blok profilden otomatik; Oda No arızada zorunlu (`*`), şikayette opsiyonel.
  - En fazla 3 fotoğraf yükleme (`pickImages`, `Image.memory` önizleme + kaldırma `X`).
  - Yalnızca şikayet türünde `"Kimliğimi memura gizle"` `SwitchListTile`.
- `MyTicketsScreen` + yeniden kullanılabilir `TicketTile(t, onTap, showRequester)`.
- `TicketDetailScreen(ticket, staffView)`:
  - 4 aşamalı `_StatusStepper` (`İletildi` → `İnceleniyor` → `İşleme Alındı` → `Çözüldü`).
  - `ticket-photos` kovasındaki fotoğrafları `createSignedUrl` (`_SignedPhoto`) ile açıp büyütülebilir `InteractiveViewer` diyalogunda göster.
  - Kronolojik olay listesi (`ticket_events`).
  - `staffView == true`: durum dropdown + resmi yanıt gönderme.
  - `staffView == false` ve bilet çözülmediyse: öğrencinin kayda ek bilgi notu ekleyebileceği alan (`addStudentTicketNote`).

### 5. Ulaşım & Ring Saatleri (`transport_screen.dart`)
- `Timer.periodic(30 sn)` ile sonraki sefere kalan süreyi güncelle.
- `Hafta içi / Hafta sonu` `SegmentedButton`; yalnızca bugünün gün tipine uyan sekmede sonraki sefer vurgulanır ve kalan süre hesaplanır.

### 6. Kantin Fiyat Listesi (`canteen_screen.dart`)
- Salt-okunur `CanteenList(items, itemTrailing)` (memur paneli `itemTrailing` ile düzenle/sil menüsü ekler).
- Üstte `"Son güncelleme: [Tarih]"`; kategori başlıkları altında ürün ve `₺` fiyatı.

### 7. Malatya Nöbetçi Eczane — Canlı (`duty_pharmacies_screen.dart`, `duty_pharmacy_service.dart`)
- **Canlı Kaynak:** API anahtarı gerektirmeyen resmi `https://www.malatyaeczaciodasi.org.tr/nobetci-eczaneler` (birincil) ve `https://malatya.eczaneleri.org/` (canlı yedek) HTML ayrıştırıcılarını kullanır. **Sahte/statik eczane listesi içermez.**
- **Ana Sayfa Widget’ı:** `DutyPharmacyCardWidget` (`CANLI` rozeti + günün ilk eczanesi + toplam sayı).
- **Ekran Aksiyonları:** İlçe filtresi, metin araması, yenileme, tek tıkla `Ara` (`tel:`), `Konum / Yol Tarifi` (Google Maps), `Kopyala`, `Paylaş`, `Resmi Sayfayı Aç`.
- **Web Notu:** Tarayıcı CORS kısıtı nedeniyle doğrudan Web’de çekim yapılamadığında sahte veri gösterilmez; kullanıcıya açıklayıcı hata + `Resmi Sayfayı Aç` butonu sunulur (canlı Supabase geçişinde Edge Function proxy ile Web’de de çekilebilir).
- **Kapsam Kararı (Prompt 27–28):** Google arama kazıma/API anahtarı ve yurda mesafe hesabı **bilinçli olarak eklenmemiştir**. Gösterilecek bilgiler **eczane adı, mahallesi/ilçesi & açık adresi, telefon numarası ve Google Maps konum bağlantısı** ile sınırlıdır.
- *Geliştiricinin Verdiği Ham Prompt (Prompt 26):* `"malatya nöbetçi eczane diye de bir cardwidgett yapıp intrenetten bu bilgileri çekip kullanıcıya vereblmemi zlazım kulllanıcı ordan rahatlıkla iletişime geçip konumunu görebilmeli adını vs vs listelenmeli güzelce nöbetçi eczaneler bunu da yap ama CANLI demo değil  ve bunu da nöbetçieczane widgetı eklendi diye belli et."`
````
