# Modül: Canlı Çamaşırhane Takibi 1–17 (`laundry-tracking`)

- **Amaç:** Çamaşırhane yoğunluğunu ve boş makine arama sorununu gerçek zamanlı makine ızgarası, kalan süre sayacı ve kötüye kullanım koruması ile çözmek.
- **İlgili Dosyalar:** `lib/features/modules/laundry_screen.dart`, `lib/features/staff/staff_announcements.dart` (`_LaundryAdmin`).
- **Veritabanı Nesneleri:** `laundry_machines`, `laundry_sessions`, `app_settings` (`laundry_max_per_user=1`, `laundry_grace_minutes=10`), `trg_sync_laundry_machines`, `start_laundry`, `finish_laundry`, `staff_set_machine_status`, `laundry_tick` (`pg_cron`).
- **İş Kuralları:**
  1. Yurdun `laundry_machine_count` değeri değiştiğinde 1–N makineler tetikleyici ile otomatik eklenir/kaldırılır.
  2. Öğrenci ekranında `Tümü / Boş / Dolu / Arızalı` filtresi ve üstte aktif kendi makinesi kontrol kartı bulunur.
  3. Süre seçimi `10–240 dk` arasındadır; hızlı seçimler: `30 dk`, `45 dk`, `1 sa`, `1 sa 30 dk`, `2 sa`.
  4. Dolu bir makineye dokunan diğer öğrenciler *"Bittiğinde Bildir"* hatırlatıcısını açıp kapatabilir.
  5. Başlatan öğrenci kimliği `laundry_machines` tablosunda değil gizli `laundry_sessions` tablosunda tutulur.
  6. `start_laundry`, `FOR UPDATE` satır kilidi ile yarış durumunu ve tek makine sınırını veritabanında zorlar.
- **Test Senaryoları:** 2. makine başlatma denemesi hata vermeli; arızalı makineye tıklanınca başlatma sheet’i açılmamalı; memur makineyi `arizali` yaptığında öğrencide kırmızı görünmeli.
