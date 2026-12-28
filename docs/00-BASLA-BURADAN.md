# cepteYURT — PDD (Prompt Driven Development) Ana Rehberi

> Bu klasör, **cepteYURT (Malatya Yurt Öğrencileri Mobil Platformu)** projesinin tüm analiz, mimari, veritabanı, arayüz, modül ve **tekrarlanabilir yapay zekâ prompt’larını** anlamına göre ayrılmış klasörlerde toplar.
> Amaç: Bu dokümanları okuyan başka bir geliştirici veya yapay zekâ asistanının, aynı veri modelini, aynı 3 izole rol panelini ve aynı güvenlik kurallarını **%80–90 eşdeğerlikte** yeniden üretebilmesidir.

---

## 1. Hangi Klasör Ne İşe Yarar?

```text
docs/
├── 00-BASLA-BURADAN.md                         # Ana rehber, kriter tablosu ve izlenebilirlik matrisi
├── 01-analiz-ve-gereksinimler/                 # "Ne yapıyoruz, hangi yurtlar/ekranlar var?"
│   ├── 01-project-overview.md                  # Problem, çözüm, 7 Malatya yurdu ve faz planı
│   ├── 02-functional-requirements.md           # FR-001..FR-055 + NFR-001..NFR-008
│   └── 07-screen-map-and-navigation.md         # 28+ ekran envanteri ve rol yönlendirme diyagramı
├── 02-mimari-ve-veritabani/                    # "Nasıl kurguladık, veriler ve güvenlik nerede?"
│   ├── 03-technical-architecture.md            # Klasör mimarisi, Riverpod, çift modlu repo
│   ├── 04-database-design.md                   # ER diyagramı, 39 tablo, 7 view, RPC, pg_cron
│   └── 06-authentication-authorization.md      # GSB Wi-Fi + .edu.tr OTP, staff_invites, RBAC ve RLS
├── 03-tasarim-ve-arayuz/                       # "Nasıl görünüyor?"
│   └── 05-ui-ux-guidelines.md                  # 3 rolün renk ayrımı, tema ve responsive kurallar
├── 04-moduller/                                # "Her modülün kendi iş kuralı şartnamesi"
│   ├── kimlik-ve-roller/
│   │   └── auth-and-profile.md
│   ├── ogrenci-paneli/
│   │   ├── student-dashboard.md
│   │   ├── official-services.md
│   │   ├── laundry-tracking.md
│   │   ├── student-square.md
│   │   ├── notifications-and-chat.md
│   │   └── personal-tools.md
│   └── yonetim-panelleri/
│       ├── staff-panel.md
│       └── admin-panel.md
└── 05-promptlar/                               # "Yapay zekâya hangi sırayla hangi prompt verildi?"
    ├── 00-kullanici-prompt-gunlugu.md          # Geliştiricinin verdiği TÜM gerçek (ham) prompt’lar
    ├── 01-kurulum-ve-veritabani/
    │   ├── 00-master-context.md                # Ortak bağlam (her prompttan önce verilir)
    │   ├── 01-project-setup.md                 # İskelet, tema, modeller, DemoBackend
    │   └── 02-database-implementation.md       # 0001..0003 SQL + seed.sql (7 yurt)
    ├── 02-kimlik-ve-roller/
    │   ├── 03-authentication-and-roles.md      # Ayrı Öğrenci/Personel giriş ekranları + AuthGate
    │   └── 20-location-locked-registration-and-dorm-requests.md # Konum kilitli kayıt, Beydağı B GPS & Yurt Talepleri
    ├── 03-ogrenci-uygulamasi/
    │   ├── 04-student-shell-home-services.md   # StudentShell, Ana Sayfa, Hizmetler, Meydan, Profil
    │   ├── 05-official-modules.md              # Konum, Duyuru, Yemek, Arıza/Şikayet, Ulaşım, Kantin
    │   ├── 06-laundry-module.md                # Canlı 1–17 çamaşırhane takibi
    │   ├── 07-swap-and-community-modules.md    # Becayiş + topluluk ilanları (kargo kodu gizli)
    │   ├── 08-chat-and-notifications.md        # Gerçek zamanlı sohbet & bildirim merkezi
    │   ├── 11-personal-tools-and-places.md     # İzin sayacı, notlar & Malatya mekan önerileri
    │   ├── 14-auto-gsb-wifi-widget.md          # Otomatik GSB Wi-Fi bağlanma & yurt analizi
    │   ├── 15-motas-live-transport-and-gps.md  # MOTAŞ canlı hat, çift yön durak & gizli GPS
    │   ├── 16-mezat-competitions-and-ux-refinements.md # Aura, Splash, Mezat/Sohbet, Yemek & Yurt konumları
│   │   ├── 18-efootball-tournament-and-admin.md # eFootball Turnuva, FİNAL YOLU, Admin Paneli & UX revizeleri
    │   ├── 19-fcm-push-and-notifications.md    # FCM Push, Edge Function, Bildirim Merkezi & Forum Yanıtları
    │   └── 22-motas-direct-http-and-map-ux.md  # MOTAŞ Doğrudan HTTP, 15 sn Poller, Net Harita & ETA Sıralaması
    ├── 04-memur-ve-yonetici-panelleri/
    │   ├── 09-staff-panel.md                   # İzole 3 sekmeli Yurt Memuru Paneli
    │   ├── 10-admin-panel.md                   # İzole 4 sekmeli Sistem Yöneticisi Paneli
    │   └── 17-admin-content-notifications-and-places.md # İçerik, Bildirim Merkezi, Geçmiş & Android İkonu
    └── 05-iyilestirme-ve-test/
        ├── 12-ui-refinement-and-rebranding.md  # cepteYURT markası, 7 yurt & panel ayrımı
        ├── 13-testing-and-verification.md      # Widget testi, RLS testleri & canlı geçiş listesi
        └── 21-meydan-dark-mode-and-performance.md # Meydan, Koyu Mod, MOTAŞ Ön Yükleme & Performans
```

---

## 2. Kriter Karşılama Özeti

| Kriter | Beklenen Minimum | cepteYURT Durumu | Kaynak Doküman |
| --- | --- | --- | --- |
| Platform | Flutter & Dart | Android, iOS, Web (Flutter 3.47+ / Dart 3.13+) | [03-technical-architecture.md](02-mimari-ve-veritabani/03-technical-architecture.md) |
| Kapsanan Yurtlar | Malatya yurtları | **7 Yurt** (3 Kız, 4 Erkek) | [01-project-overview.md](01-analiz-ve-gereksinimler/01-project-overview.md) |
| Veri Modeli | En az 15 tablo | **39 PostgreSQL tablosu**, 13 ENUM, 7 görünüm, 12+ RPC | [04-database-design.md](02-mimari-ve-veritabani/04-database-design.md) |
| Mobil Ekran | En az 15 ekran | **28+ benzersiz ekran/alt görünüm** | [07-screen-map-and-navigation.md](01-analiz-ve-gereksinimler/07-screen-map-and-navigation.md) |
| Backend & Canlılık | Remote backend | Supabase (PostgreSQL, Realtime, Storage, `pg_cron`) | `supabase/migrations/` |
| Auth & Güvenlik | Auth + Backend RLS | İlk kayıtta **GSB Wi-Fi** + `.edu.tr` + şifre + OTP; sonrası her ağdan giriş; memur/admin kullanıcı adı + şifre; 34 tabloda RLS | [06-authentication-authorization.md](02-mimari-ve-veritabani/06-authentication-authorization.md) |
| Çoklu Rol | Birden fazla rol | **3 ayrı rol & 3 ayrı Shell:** `StudentShell`, `StaffShell`, `AdminShell` | [staff-panel.md](04-moduller/yonetim-panelleri/staff-panel.md), [admin-panel.md](04-moduller/yonetim-panelleri/admin-panel.md) |

---

## 3. Uçtan Uca İzlenebilirlik Matrisi

| Gereksinim Grubu | Modül Şartnamesi | AI Prompt Dosyası | Ana Kaynak Kodlar |
| --- | --- | --- | --- |
| FR-001..006 Auth & Kurulum | [auth-and-profile.md](04-moduller/kimlik-ve-roller/auth-and-profile.md) | [03-authentication-and-roles.md](05-promptlar/02-kimlik-ve-roller/03-authentication-and-roles.md) | `lib/main.dart`, `lib/features/auth/*` |
| FR-007..012 Ana Sayfa & Hizmetler | [student-dashboard.md](04-moduller/ogrenci-paneli/student-dashboard.md) | [04-student-shell-home-services.md](05-promptlar/03-ogrenci-uygulamasi/04-student-shell-home-services.md) | `student_shell.dart`, `home_screen.dart`, `services_screen.dart` |
| FR-013..023 Resmi İşlemler | [official-services.md](04-moduller/ogrenci-paneli/official-services.md) | [05-official-modules.md](05-promptlar/03-ogrenci-uygulamasi/05-official-modules.md) | `announcements`, `meals`, `tickets`, `dorm_locations`, `transport`, `canteen` |
| FR-024..027 Çamaşırhane | [laundry-tracking.md](04-moduller/ogrenci-paneli/laundry-tracking.md) | [06-laundry-module.md](05-promptlar/03-ogrenci-uygulamasi/06-laundry-module.md) | `laundry_screen.dart` |
| FR-028..036 Öğrenci Meydanı | [student-square.md](04-moduller/ogrenci-paneli/student-square.md) | [07-swap-and-community-modules.md](05-promptlar/03-ogrenci-uygulamasi/07-swap-and-community-modules.md) | `square_screen.dart`, `swap_screens.dart`, `posts_screens.dart`, `places_screen.dart` |
| FR-037..038 Sohbet & Bildirim | [notifications-and-chat.md](04-moduller/ogrenci-paneli/notifications-and-chat.md) | [08-chat-and-notifications.md](05-promptlar/03-ogrenci-uygulamasi/08-chat-and-notifications.md) | `chat_screens.dart`, `notifications_screen.dart` |
| FR-039..040 Kişisel Araçlar | [personal-tools.md](04-moduller/ogrenci-paneli/personal-tools.md) | [11-personal-tools-and-places.md](05-promptlar/03-ogrenci-uygulamasi/11-personal-tools-and-places.md) | `leave_screen.dart` |
| FR-041..043 Yurt Memuru Paneli | [staff-panel.md](04-moduller/yonetim-panelleri/staff-panel.md) | [09-staff-panel.md](05-promptlar/04-memur-ve-yonetici-panelleri/09-staff-panel.md) | `lib/features/staff/*` |
| FR-044..048 Sistem Yöneticisi | [admin-panel.md](04-moduller/yonetim-panelleri/admin-panel.md) | [10-admin-panel.md](05-promptlar/04-memur-ve-yonetici-panelleri/10-admin-panel.md) | `lib/features/admin/admin_shell.dart` |
| Marka, 7 Yurt & Test | — | [12-ui-refinement-and-rebranding.md](05-promptlar/05-iyilestirme-ve-test/12-ui-refinement-and-rebranding.md), [13-testing-and-verification.md](05-promptlar/05-iyilestirme-ve-test/13-testing-and-verification.md) | `seed.sql`, `demo_backend.dart`, `test/widget_test.dart` |

---

## 4. Geliştirme Aşama Günlüğü

| Aşama | Yapılan Değişiklik | İlgili Klasör |
| --- | --- | --- |
| **1 — Analiz** | İki bölgeli mimari, gereksinimler ve ekran haritası çıkarıldı. | `01-analiz-ve-gereksinimler/` |
| **2 — Mimari & DB** | 34 tablolu PostgreSQL şeması (`gsb_network_rules` dahil), tetikleyiciler, RPC’ler ve RLS oluşturuldu. | `02-mimari-ve-veritabani/` |
| **3 — Tasarım & UI** | 3 rolün görsel ayrımı, açık/koyu tema ve ortak bileşenler tanımlandı. | `03-tasarim-ve-arayuz/` |
| **4 — Modüller & Kodlama** | Öğrenci, Memur ve Yönetici panelleri modül şartnamelerine göre geliştirildi. | `04-moduller/`, `05-promptlar/01..04` |
| **5 — Yurt Adları & Ayrım** | 7 Malatya yurdu (`Battalgazi Erkek Öğrenci Yurdu` dahil) ve `cepteYURT` markası eklendi; 3 panel ve 2 giriş ekranı kesin olarak ayrıldı. | `05-promptlar/05-iyilestirme-ve-test/` |
| **6 — GSB Wi-Fi, Temiz Arayüz & Forum** | GSB Wi-Fi ilk kayıt + personel kullanıcı adı girişi eklendi; tüm `Demo` etiketleri kaldırıldı; saat pencereli yemekhane yorumları (`06–16` / `16–23`) ve 3 günlük öğrenci toplu forumu geliştirildi; tüm gerçek prompt’lar günlüğe işlendi. | `05-promptlar/00-kullanici-prompt-gunlugu.md`, `02-kimlik-ve-roller/`, `03-ogrenci-uygulamasi/` |
| **7 — Canlıya Geçiş & MOTAŞ/Admin Geliştirmeleri** | Canlı Supabase bağlantısı, `NotchDock` + `AuraHeader` + Splash, MOTAŞ canlı SSR & gizli WebView GPS, Admin Bildirim Merkezi + Gönderilenler Widget’ı, Android bildirim ikonu, gerçek 7 yurt koordinatı, düzenlenebilir yemek puanı, Mezat & Sohbet sadeleştirmesi tamamlandı; **44/44 test geçti**. | `05-promptlar/00-kullanici-prompt-gunlugu.md`, `15..17*.md`, `13-testing-and-verification.md` |
| **8 — eFootball Turnuvası, FİNAL YOLU & MOTAŞ Ön Yükleme** | 64 kişilik simetrik `FİNAL YOLU` (`InteractiveViewer`, `★ Sen` altın vurgu, `EŞLEŞMELER` perde geçişi, neon tema), 4 sekmeli Admin eFootball Paneli, `Maçtan çekil`, Forum anonim + Mezat/Yemek/GSB Wi-Fi UX, tema kalıcılığı, MOTAŞ çevrimdışı koruması ve `TransportPreloadService` açılış ön yüklemesi tamamlandı; **60/60 test geçti**. | `05-promptlar/00-kullanici-prompt-gunlugu.md`, `15*.md`, `18*.md` |
| **9 — FCM Push Bildirimleri & Forum Yanıtları** | `0011..0013` SQL + `send-push` Edge Function + `PushNotificationService` ile uygulama kapalıyken gerçek FCM push bildirimleri (`07:15`/`15:50` yemek cron, forum, mezat/becayiş, turnuva, `📣 Yönetim Duyurusu`), `NotificationsScreen` silme/tümünü okundu işaretleme ve forum yorum yanıtı/güven skoru uyarısı tamamlandı. | `05-promptlar/03-ogrenci-uygulamasi/19-fcm-push-and-notifications.md` |
| **10 — Konum Kilitli Kayıt, Yurt Talepleri, Meydan & Performans** | TC/GSB şifresiz sade kayıt + konum kilitli yurt, `ProfileSetupScreen` & Profil Blok kaldırılması, Beydağı B Kaşifler Sokak (`38.340155, 38.419328`) + taze `15 sn/50 m` GPS, `0015` Yurt Değişim Talebi (`Talep Et` & Admin `Yurt Talepleri`), Meydan `Toplu Forum → Mezat → Mekan` + tam koyu mod kontrastı, gizli MOTAŞ ön ısıtma ve Flutter performans optimizasyonları tamamlandı; **65/65 test geçti**. | `20*.md`, `21*.md`, `00-kullanici-prompt-gunlugu.md` |
| **11 — 10 Yurt, Zorunlu SS, Dinamik Liyakat Puanı & MOTAŞ Direct HTTP** | Doğrudan seçilebilir temalı `_DormPickerSheet` + **3 yeni yurt** (`TÜGVA`, `Ayşe Kurel`, `Sultanlar Sarayı` — `0016..0017`), Sol Drawer **Engellenen Kullanıcılar** + tüm şikayetlere opsiyonel/eFootball zorunlu **SS** (`0018`), dinamik Admin Liyakat Puanı + `<= 50` **Okuyucu Modu** + hata geri alma (`0019`), `MotasDirectApi` (~300 ms HTTP + 15 sn poller + 3 sn spinner + net `16.5` harita + ETA sıralaması) tamamlandı. | `22*.md`, `00-kullanici-prompt-gunlugu.md` |
