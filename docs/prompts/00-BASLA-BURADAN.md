# cepteYURT — PDD (Prompt Driven Development) Ana Rehberi

> Bu klasör, **cepteYURT (Malatya Yurt Öğrencileri Mobil Platformu)** projesinin tüm analiz, mimari, veritabanı, arayüz, modül ve **tekrarlanabilir yapay zekâ prompt’larını** anlamına göre ayrılmış klasörlerde toplar.
> Amaç: Bu dokümanları okuyan başka bir geliştirici veya yapay zekâ asistanının, aynı veri modelini, aynı 2 izole rol panelini (Öğrenci & Admin) ve aynı güvenlik kurallarını **%80–90 eşdeğerlikte** yeniden üretebilmesidir.

---

## 1. Hangi Klasör Ne İşe Yarar?

```text
docs/prompts/
├── 00-BASLA-BURADAN.md                         # Ana rehber, kriter tablosu ve izlenebilirlik matrisi
├── 00-kullanici-prompt-gunlugu.md              # Geliştiricinin verdiği TÜM gerçek (ham) prompt’lar
├── README.md                                   # Paket indeksi
├── 01-analiz-ve-gereksinimler/                 # "Ne yapıyoruz, hangi yurtlar/ekranlar var?"
├── 02-mimari-ve-veritabani/                    # "Nasıl kurguladık, veriler ve güvenlik nerede?"
├── 03-tasarim-ve-arayuz/                       # "Nasıl görünüyor?"
├── Security/                                   # Kimlik doğrulama & rol/RLS yetkilendirme promptları
├── Modules/                                    # Her modül için base.md (akış) + authz.md (yetki)
├── Screens/                                    # Tüm ana ekranlar için UI, durum ve etkileşim promptları
├── Rules/                                      # Güven skoru, yurt/GSB, moderasyon ve performans kuralları
└── 05-ai-promptlari/                           # "Yapay zekâya hangi sırayla hangi prompt verildi?"
    ├── 01-kurulum-ve-veritabani/
    │   ├── 00-master-context.md                # Ortak bağlam (her prompttan önce verilir)
    │   ├── 01-project-setup.md                 # İskelet, tema, modeller, DemoBackend
    │   └── 02-database-implementation.md       # 0001..0003 SQL + seed.sql
    ├── 02-kimlik-ve-roller/
    │   ├── 03-authentication-and-roles.md      # Öğrenci/Admin giriş + AuthGate
    │   ├── 20-location-locked-registration-and-dorm-requests.md # Konum kilitli kayıt, Beydağı B GPS & Yurt Talepleri
    ├── 03-ogrenci-uygulamasi/
    │   ├── 04-student-shell-home-services.md   # StudentShell, Ana Sayfa, Hizmetler, Meydan, Profil
    │   ├── 05-official-modules.md              # Konum, Duyuru, Yemek, Arıza/Şikayet, Ulaşım, Kantin
    │   ├── 06-laundry-module.md                # Canlı 1–17 çamaşırhane takibi
    │   ├── 07-swap-and-community-modules.md    # Becayiş + topluluk ilanları (kargo kodu gizli)
    │   ├── 08-chat-and-notifications.md        # Gerçek zamanlı sohbet & bildirim merkezi
    │   ├── 11-personal-tools-and-places.md     # Malatya mekan önerileri
    │   ├── 14-auto-gsb-wifi-widget.md          # Otomatik GSB Wi-Fi bağlanma & yurt analizi
    │   ├── 15-motas-live-transport-and-gps.md  # MOTAŞ canlı hat, çift yön durak & gizli GPS
    │   ├── 16-mezat-competitions-and-ux-refinements.md # Aura, Splash, Mezat/Sohbet, Yemek & Yurt konumları
    │   ├── 18-efootball-tournament-and-admin.md # eFootball Turnuva, FİNAL YOLU, Admin Paneli & UX revizeleri
    │   ├── 19-fcm-push-and-notifications.md    # FCM Push, Edge Function, Bildirim Merkezi & Forum Yanıtları
    │   ├── 22-motas-direct-http-and-map-ux.md  # MOTAŞ Doğrudan HTTP, 15 sn Poller, Net Harita & ETA Sıralaması
    │   ├── 24-forum-mezat-places-chat-and-ux.md # 3 seviyeli kapsam, Instagram yorum, Mekan şikayet & Sohbet rozeti (0021)
    │   └── 25-efootball-rounds-concurrency-and-champions.md # Tur takvimi, atomik RPC kilit & kalıcı şampiyonlar (0022)
    ├── 04-yonetici-paneli/
    │   ├── 10-admin-panel.md                   # İzole 5 sekmeli Sistem Yöneticisi Paneli
    │   └── 17-admin-content-notifications-and-places.md # İçerik, Bildirim Merkezi, Geçmiş & Android İkonu
    └── 05-iyilestirme-ve-test/
        ├── 12-ui-refinement-and-rebranding.md  # cepteYURT markası & panel ayrımı
        ├── 13-testing-and-verification.md      # Widget testi, RLS testleri & canlı geçiş listesi
        └── 21-meydan-dark-mode-and-performance.md # Meydan, Koyu Mod, MOTAŞ Ön Yükleme & Performans
```

---

## 2. Kriter Karşılama Özeti

| Kriter | Beklenen Minimum | cepteYURT Durumu | Kaynak Doküman |
| --- | --- | --- | --- |
| Platform | Flutter & Dart | Android, iOS, Web (Flutter 3.47+ / Dart 3.13+) | [03-technical-architecture.md](02-mimari-ve-veritabani/03-technical-architecture.md) |
| Kapsanan Yurtlar | Malatya yurtları | **10 Yurt** (4 Kız, 6 Erkek) | [01-project-overview.md](01-analiz-ve-gereksinimler/01-project-overview.md) |
| Veri Modeli | En az 15 tablo | **39+ PostgreSQL tablosu**, 13 ENUM, 7 görünüm, 15+ RPC | [04-database-design.md](02-mimari-ve-veritabani/04-database-design.md) |
| Mobil Ekran | En az 15 ekran | **28+ benzersiz ekran/alt görünüm** | [07-screen-map-and-navigation.md](01-analiz-ve-gereksinimler/07-screen-map-and-navigation.md) |
| Backend & Canlılık | Remote backend | Supabase (PostgreSQL, Realtime, Storage, `pg_cron`) | `supabase/migrations/` |
| Auth & Güvenlik | Auth + Backend RLS | İlk kayıtta **GSB Wi-Fi** + Malatya konumu + şifre + OTP; sonrası her ağdan giriş; admin kullanıcı adı + şifre; tüm tablolarda RLS | [06-authentication-authorization.md](02-mimari-ve-veritabani/06-authentication-authorization.md) |
| Çoklu Rol | Birden fazla rol | **2 izole rol & Shell:** `StudentShell`, `AdminShell` (`AdminShell` Aşama 12’de kaldırıldı) | [Admin/authz.md](Modules/Admin/authz.md) |

---

## 3. Uçtan Uca İzlenebilirlik Matrisi

| Gereksinim Grubu | PDD Modül & Ekran Paketi | AI Prompt Dosyası | Ana Kaynak Kodlar |
| --- | --- | --- | --- |
| FR-001..006 Auth & Kurulum | [Authentication.md](Security/Authentication.md), [LoginScreen.md](Screens/LoginScreen.md) | [03-authentication-and-roles.md](05-ai-promptlari/02-kimlik-ve-roller/03-authentication-and-roles.md) | `lib/main.dart`, `lib/features/auth/*` |
| FR-007..012 Ana Sayfa & Hizmetler | [Student/base.md](Modules/Student/base.md), [StudentShell.md](Screens/StudentShell.md) | [04-student-shell-home-services.md](05-ai-promptlari/03-ogrenci-uygulamasi/04-student-shell-home-services.md) | `student_shell.dart`, `home_screen.dart`, `services_screen.dart` |
| FR-013..023 Resmi İşlemler | [Meals/base.md](Modules/Meals/base.md), [Transport/base.md](Modules/Transport/base.md) | [05-official-modules.md](05-ai-promptlari/03-ogrenci-uygulamasi/05-official-modules.md) | `announcements`, `meals`, `tickets`, `dorm_locations`, `transport`, `canteen` |
| FR-024..027 Çamaşırhane | [Laundry/base.md](Modules/Laundry/base.md), [LaundryScreen.md](Screens/LaundryScreen.md) | [06-laundry-module.md](05-ai-promptlari/03-ogrenci-uygulamasi/06-laundry-module.md) | `laundry_screen.dart` |
| FR-028..036 Öğrenci Meydanı | [Forum/base.md](Modules/Forum/base.md), [Mezat/base.md](Modules/Mezat/base.md), [Places/base.md](Modules/Places/base.md) | [07-swap-and-community-modules.md](05-ai-promptlari/03-ogrenci-uygulamasi/07-swap-and-community-modules.md), [24-forum-mezat-places-chat-and-ux.md](05-ai-promptlari/03-ogrenci-uygulamasi/24-forum-mezat-places-chat-and-ux.md) | `square_screen.dart`, `forum_screens.dart`, `mezat_screens.dart`, `places_screen.dart` |
| FR-037..038 Sohbet & Bildirim | [ChatAndNotifications/base.md](Modules/ChatAndNotifications/base.md), [ChatScreen.md](Screens/ChatScreen.md) | [08-chat-and-notifications.md](05-ai-promptlari/03-ogrenci-uygulamasi/08-chat-and-notifications.md), [19-fcm-push-and-notifications.md](05-ai-promptlari/03-ogrenci-uygulamasi/19-fcm-push-and-notifications.md) | `chat_screens.dart`, `notifications_screen.dart` |
| FR-039..040 Kişisel Araçlar *(kaldırıldı)* | [Places/base.md](Modules/Places/base.md) | [11-personal-tools-and-places.md](05-ai-promptlari/03-ogrenci-uygulamasi/11-personal-tools-and-places.md) | `places_screen.dart` |
| FR-044..048 Sistem Yöneticisi | [Admin/base.md](Modules/Admin/base.md), [AdminShell.md](Screens/AdminShell.md) | [10-admin-panel.md](05-ai-promptlari/04-yonetici-paneli/10-admin-panel.md), [17-admin-content-notifications-and-places.md](05-ai-promptlari/04-yonetici-paneli/17-admin-content-notifications-and-places.md) | `lib/features/admin/*` |
| Marka, 10 Yurt & Test | — | [12-ui-refinement-and-rebranding.md](05-ai-promptlari/05-iyilestirme-ve-test/12-ui-refinement-and-rebranding.md), [13-testing-and-verification.md](05-ai-promptlari/05-iyilestirme-ve-test/13-testing-and-verification.md) | `seed.sql`, `demo_backend.dart`, `test/widget_test.dart` |

---

## 4. Geliştirme Aşama Günlüğü

| Aşama | Yapılan Değişiklik | İlgili Klasör |
| --- | --- | --- |
| **1 — Analiz** | İki bölgeli mimari, gereksinimler ve ekran haritası çıkarıldı. | `01-analiz-ve-gereksinimler/` |
| **2 — Mimari & DB** | 34 tablolu PostgreSQL şeması (`gsb_network_rules` dahil), tetikleyiciler, RPC’ler ve RLS oluşturuldu. | `02-mimari-ve-veritabani/` |
| **3 — Tasarım & UI** | Rol bazlı görsel ayrım, açık/koyu tema ve ortak bileşenler tanımlandı. | `03-tasarim-ve-arayuz/` |
| **4 — Modüller & Kodlama** | Öğrenci ve Yönetici panelleri modül ve ekran promptlarına göre geliştirildi. | `Modules/`, `Screens/`, `05-ai-promptlari/01..04` |
| **5 — Yurt Adları & Ayrım** | 7 Malatya yurdu (`Battalgazi Erkek Öğrenci Yurdu` dahil) ve `cepteYURT` markası eklendi. | `05-ai-promptlari/05-iyilestirme-ve-test/` |
| **6 — GSB Wi-Fi, Temiz Arayüz & Forum** | GSB Wi-Fi ilk kayıt + kullanıcı adı girişi eklendi; tüm `Demo` etiketleri kaldırıldı; saat pencereli yemekhane yorumları (`06–16` / `16–23`) ve 3 günlük öğrenci toplu forumu geliştirildi; tüm gerçek prompt’lar günlüğe işlendi. | `05-ai-promptlari/00-kullanici-prompt-gunlugu.md`, `02-kimlik-ve-roller/`, `03-ogrenci-uygulamasi/` |
| **7 — Canlıya Geçiş & MOTAŞ/Admin Geliştirmeleri** | Canlı Supabase bağlantısı, `NotchDock` + `AuraHeader` + Splash, MOTAŞ canlı SSR & gizli WebView GPS, Admin Bildirim Merkezi + Gönderilenler Widget’ı, Android bildirim ikonu, gerçek 7 yurt koordinatı, düzenlenebilir yemek puanı, Mezat & Sohbet sadeleştirmesi tamamlandı; **44/44 test geçti**. | `05-ai-promptlari/00-kullanici-prompt-gunlugu.md`, `15..17*.md`, `13-testing-and-verification.md` |
| **8 — eFootball Turnuvası, FİNAL YOLU & MOTAŞ Ön Yükleme** | 64 kişilik simetrik `FİNAL YOLU` (`InteractiveViewer`, `★ Sen` altın vurgu, `EŞLEŞMELER` perde geçişi, neon tema), 4 sekmeli Admin eFootball Paneli, `Maçtan çekil`, Forum anonim + Mezat/Yemek/GSB Wi-Fi UX, tema kalıcılığı, MOTAŞ çevrimdışı koruması ve `TransportPreloadService` açılış ön yüklemesi tamamlandı; **60/60 test geçti**. | `05-ai-promptlari/00-kullanici-prompt-gunlugu.md`, `15*.md`, `18*.md` |
| **9 — FCM Push Bildirimleri & Forum Yanıtları** | `0011..0013` SQL + `send-push` Edge Function + `PushNotificationService` ile uygulama kapalıyken gerçek FCM push bildirimleri (`07:15`/`15:50` yemek cron, forum, mezat/becayiş, turnuva, `📣 Yönetim Duyurusu`), `NotificationsScreen` silme/tümünü okundu işaretleme ve forum yorum yanıtı/güven skoru uyarısı tamamlandı. | `05-ai-promptlari/03-ogrenci-uygulamasi/19-fcm-push-and-notifications.md` |
| **10 — Konum Kilitli Kayıt, Yurt Talepleri, Meydan & Performans** | TC/GSB şifresiz sade kayıt + konum kilitli yurt, `ProfileSetupScreen` & Profil Blok kaldırılması, Beydağı B Kaşifler Sokak (`38.340155, 38.419328`) + taze `15 sn/50 m` GPS, `0015` Yurt Değişim Talebi (`Talep Et` & Admin `Yurt Talepleri`), Meydan `Toplu Forum → Mezat → Mekan` + tam koyu mod kontrastı, gizli MOTAŞ ön ısıtma ve Flutter performans optimizasyonları tamamlandı; **65/65 test geçti**. | `20*.md`, `21*.md`, `00-kullanici-prompt-gunlugu.md` |
| **11 — 10 Yurt, Zorunlu SS, Dinamik Liyakat Puanı & MOTAŞ Direct HTTP** | Doğrudan seçilebilir temalı `_DormPickerSheet` + **3 yeni yurt** (`TÜGVA`, `Ayşe Kurel`, `Sultanlar Sarayı` — `0016..0017`), Sol Drawer **Engellenen Kullanıcılar** + tüm şikayetlere opsiyonel/eFootball zorunlu **SS** (`0018`), dinamik Admin Liyakat Puanı + `<= 50` **Okuyucu Modu** + hata geri alma (`0019`), `MotasDirectApi` (~300 ms HTTP + 15 sn poller + 3 sn spinner + net `16.5` harita + ETA sıralaması) tamamlandı. | `22*.md`, `00-kullanici-prompt-gunlugu.md` |
| **12 — 2 Rollü Mimari, 3 Seviyeli Forum/Mezat, Sohbet Rozeti & eFootball Şampiyonlar** | `UserRole.admin` / `AdminShell` temizliği (`0020`), İzin Sayacı & Sabitlenen Kısayolların kaldırılması, Forum Instagram yanıt + şikayet, Mezat/Forum 3 seviyeli yurt kapsamı (`0021` + `seed_realistic_mezat.sql`), Mekan arama/şikayet + Admin `Şikayet` sekmesi, Sohbet okunmamış rozeti & tek `AuraHeader`, eFootball tur takvimi + atomik RPC kilit (`0022`) + kalıcı `Daha Önceki Turnuva Kazananları` tamamlandı; **69/69 test geçti** ve PDD `docs/prompts/` altında standartlaştırıldı. | `23..25*.md`, `00-kullanici-prompt-gunlugu.md` |
