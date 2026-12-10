# cepteYURT — Malatya Yurt Öğrencileri Mobil Platformu

Malatya’daki 4 üniversite yurdunda barınan öğrenciler ile yurt yönetimi arasındaki süreçleri tek mobil istemcide toplayan, ancak **hem arayüz hem de veritabanı yetki düzeyinde** resmi işlemleri ve öğrenci topluluk alanlarını kesin çizgilerle ayıran **İki Bölgeli** Flutter & Supabase mobil uygulaması.

---

## Temel Mimari: İki Bölgeli Tasarım

1. **Resmi Yurt İşlemleri (Yönetim Entegreli)**
   - **Duyurular & Acil Bildirimler:** Tüm yurda veya seçili bloklara hedefli resmi duyurular ve öne çıkan slider akışı.
   - **Yemek Menüsü & Talep–İstek:** Günlük/haftalık kahvaltı ve akşam yemeği listesi, kalori bilgisi, öğün başına tekil 1–5 yıldız puanlama, canlı *Yemekhaneden / Dışarıdan Yedim* katılım oylaması ve `+1` destek sıralamalı yemek istek panosu.
   - **Arıza & Anonim Şikayet Biletleri:** En fazla 3 fotoğraflı talep oluşturma, yalnızca şikayetlerde geçerli *"Kimliğimi memura gizle"* anonimlik seçeneği ve 4 aşamalı canlı durum zaman çizelgesi (`İletildi → İnceleniyor → İşleme Alındı → Çözüldü`).
   - **Yurt Konum & Adres Rehberi:** Malatya’daki 4 yurdun açık adresi, tek tıkla adres kopyalama, haritada yol tarifi açma, paylaşma, danışma telefonu ve en yakın durak bilgisi.
   - **Ulaşım & Ring Saatleri:** Hafta içi / hafta sonu ayrımı ve sonraki sefere kalan süre sayacı.
   - **Kantin Fiyat Listesi:** Kategorili salt-okunur güncel fiyat rehberi.

2. **Öğrenci Meydanı (Yurt Memurlarına Tamamen Kapalı)**
   - **Canlı Çamaşırhane Takibi (1–17):** Boş, Dolu (canlı geri sayım) ve Arızalı makine ızgarası, *"Bittiğinde Bildir"* hatırlatıcısı ve aynı anda tek makine kilitleme koruması.
   - **Becayiş (Yurtlar Arası Nakil):** Kız/Erkek yurt tipine göre otomatik filtreleme, **Otomatik Çapraz Eşleşme**, onaylı uygulama içi sohbet ve tamamlanan ilanların otomatik arşivlenmesi.
   - **İkinci El & Eşya Devri, Yol Arkadaşı, Ortak Sipariş:** Kategorili/fotoğraflı ilanlar ve katılımcı grup sohbetleri.
   - **Ödünç & Acil İhtiyaç:** 24 saat sonunda otomatik yayından kalkan blok içi yardımlaşma panosu.
   - **Kargo Yardımlaşma:** Teslimat kodu ilanda gizlenir; yalnızca ilan sahibi talebi onayladığında özel sohbetten iletilir.
   - **Oyun & Spor (4. Aranıyor), Yurt İçi Yetenek & Destek, Malatya Mekan Önerileri:** Süreli etkinlik odaları, ücretsiz/sembolik ücretli öğrenci desteği ve öğrenci indirimi rozetli mekan rehberi.

3. **Rol Bazlı Yönetim Paneli**
   - **Yurt Memuru Paneli (3 Sekme):** Öğrenci sosyal alanlarını hiç görmez; yalnızca görevli olduğu yurdun *Gelen Talepler*, *Duyuru & Tesis (arızalı çamaşır makinesi yönetimi)* ve *Yemek & Kantin* ekranlarına erişir.
   - **Sistem Yöneticisi Paneli:** Tüm yurtlar için istatistikler, yurt/kapasite/koordinat yönetimi, personel yetkilendirme (`staff_invites`) ve şikayet moderasyonu.

---

## Teknoloji Yığını

- **İstemci:** Flutter 3 / Dart 3 (`flutter_riverpod`, `supabase_flutter`, `intl`, `image_picker`, `url_launcher`, `share_plus`, `uuid`)
- **Arka Uç & Veritabanı:** Supabase (PostgreSQL, Row Level Security / RLS, RPC fonksiyonları, Realtime WebSocket, Storage, `pg_cron`)
- **Canlı Demo Modu:** Supabase yapılandırması olmadan da tüm Öğrenci, Yurt Memuru ve Sistem Yöneticisi akışlarının anında denenebilmesi için yerleşik bellek içi `DemoBackend` içerir.

---

## Veritabanı Kurulumu (Supabase)

`supabase/` klasöründeki SQL dosyalarını Supabase SQL Editor üzerinden sırayla çalıştırın:

1. `supabase/migrations/0001_schema.sql` — Tablolar, enum tipleri ve indeksler
2. `supabase/migrations/0002_logic.sql` — `.edu.tr` alan adı doğrulama tetikleyicileri, çapraz becayiş eşleşmesi, çamaşırhane & bilet RPC’leri ve görünümler
3. `supabase/migrations/0003_rls_storage.sql` — Row Level Security (RLS) politikaları, Storage kovaları, Realtime yayını ve `pg_cron` görevleri
4. `supabase/seed.sql` — Malatya’daki 4 yurt, bloklar, kantin, ulaşım ve mekan başlangıç verileri

---

## Çalıştırma

### 1. Hızlı Demo / Sunum Modu (Ek kurulum gerektirmez)
```bash
flutter pub get
flutter run -d chrome
```

### 2. Canlı Supabase Bağlantısı ile Çalıştırma
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://PROJE_ID.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=SUPABASE_ANON_KEY
```

### Analiz ve Testler
```bash
dart analyze
flutter test
```
