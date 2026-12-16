# 03 — Teknik Mimari (`cepteYURT`)

## 1. Mimari Genel Bakış

`cepteYURT`, **Özellik Bazlı (Feature-First) + Repository Deseni + Riverpod 3** mimarisini kullanır. Tek bir `Supabase` bağlantı katmanı, geliştirme ve sunum kolaylığı için aynı arayüz sözleşmesini koruyan bellek içi bir `DemoBackend` ile çift modlu olarak çalışır.

```mermaid
flowchart TB
  subgraph Client["Flutter İstemci (Android / iOS / Web)"]
    UI["Features / Screens\n(Auth, StudentShell, StaffShell, AdminShell)"]
    State["Riverpod 3 Providers\n(lib/data/providers.dart)"]
    Repo["Repositories\n(CoreRepo & CommunityRepo)"]
    Core["Core & Models\n(Tema, Biçimlendirme, AsyncView, Dart Modelleri)"]
  end

  subgraph Mode["Çalışma Modu Seçimi"]
    SB["Supabase Cloud Backend\n(--dart-define tanımlıysa)"]
    Demo["DemoBackend (In-Memory)\n(Önizleme / Sunum Modu)"]
  end

  subgraph Backend["Supabase (PostgreSQL)"]
    Auth["Auth (.edu.tr + OTP)"]
    DB["PostgreSQL (33 Tablo + RLS + RPC + Views)"]
    RT["Realtime WebSocket"]
    ST["Storage (3 Bucket)"]
    CRON["pg_cron (laundry_tick, cleanup_expired)"]
  end

  UI --> State
  UI --> Core
  State --> Repo
  Repo --> Core
  Repo --> SB
  Repo --> Demo
  SB --> Auth
  SB --> DB
  SB --> RT
  SB --> ST
  CRON --> DB
```

---

## 2. Klasör ve Katman Yapısı

```text
malatya_yurt/
├── docs/                           # PDD analiz, tasarım, modül ve prompt dokümanları
├── supabase/
│   ├── migrations/
│   │   ├── 0001_schema.sql         # 13 ENUM, 33 tablo, kısıtlar ve indeksler
│   │   ├── 0002_logic.sql          # Tetikleyiciler, RPC fonksiyonları ve 7 görünüm
│   │   └── 0003_rls_storage.sql    # RLS politikaları, Storage, Realtime, pg_cron
│   └── seed.sql                    # 7 Malatya yurdu, bloklar, kantin, ulaşım, mekanlar
├── lib/
│   ├── main.dart                   # CepteYurtApp, Supabase init, AuthGate, DemoRoleBanner
│   ├── core/
│   │   └── core.dart               # AppConfig, AppColors, buildTheme(), tarih/fiyat formatlayıcı,
│   │                               # toast/run/confirm yardımcıları, AsyncView, EmptyState, Pill, ChipBar
│   ├── models/
│   │   └── models.dart             # Tüm Dart veri modelleri (Profile, StaffInvite, Dormitory, Ticket, vb.)
│   ├── data/
│   │   ├── demo_backend.dart       # Önizleme/sunum için 7 yurtlu ve çok rollü bellek içi veri kaynağı
│   │   ├── repos.dart              # CoreRepo ve CommunityRepo (Supabase + DemoBackend soyutlaması)
│   │   └── providers.dart          # Riverpod 3 Provider/Notifier/StreamProvider/FutureProvider tanımları
│   └── features/
│       ├── modules.dart            # 18 modüllü Hizmetler Kataloğu kayıt defteri (ModuleDef)
│       ├── auth/
│       │   ├── login_screen.dart          # Öğrenci giriş/kayıt (.edu.tr + OTP)
│       │   ├── staff_login_screen.dart    # Ayrı Yurt Memuru / Yönetici giriş ekranı
│       │   └── profile_setup_screen.dart  # Zorunlu ilk kurulum & profil düzenleme
│       ├── shell/
│       │   └── student_shell.dart         # İzole 4 sekmeli Öğrenci kabuğu
│       ├── home/
│       │   └── home_screen.dart           # Ana Sayfa (Dashboard)
│       ├── services/
│       │   └── services_screen.dart       # Aranabilir & pinlenebilir 18 modül kataloğu
│       ├── square/
│       │   └── square_screen.dart         # Memura kapalı sekmeli Öğrenci Meydanı
│       ├── profile/
│       │   └── profile_screen.dart        # Dijital Öğrenci Kartı, talepler, tema & bildirim ayarları
│       ├── modules/                       # Öğrenci fonksiyonel ekranları (12 dosya)
│       │   ├── announcements_screen.dart
│       │   ├── canteen_screen.dart
│       │   ├── chat_screens.dart
│       │   ├── dorm_locations_screen.dart
│       │   ├── laundry_screen.dart
│       │   ├── leave_screen.dart
│       │   ├── meals_screen.dart
│       │   ├── notifications_screen.dart
│       │   ├── places_screen.dart
│       │   ├── posts_screens.dart
│       │   ├── shared.dart
│       │   ├── swap_screens.dart
│       │   ├── tickets_screens.dart
│       │   └── transport_screen.dart
│       ├── staff/                         # İzole 3 sekmeli Yurt Memuru Paneli
│       │   ├── staff_shell.dart
│       │   ├── staff_tickets.dart
│       │   ├── staff_announcements.dart
│       │   └── staff_meals.dart
│       └── admin/                         # İzole 4 sekmeli Sistem Yöneticisi Paneli
│           └── admin_shell.dart
└── test/
    └── widget_test.dart            # Giriş ayrımı, 3 rol paneli ve 7 yurt doğrulama testi
```

---

## 3. Kullanılan Paketler ve Gerekçeleri

| Paket | Amaç |
| --- | --- |
| `supabase_flutter` | Auth OTP, PostgREST CRUD, RPC çağrıları, Realtime WebSocket, Storage yükleme/imzalı URL |
| `flutter_riverpod` | Reaktif durum yönetimi, aile bazlı önbellekleme (`family`), otomatik bellek temizliği (`autoDispose`) |
| `flutter_localizations` & `intl` | Türkçe (`tr_TR`) tarih, gün adı, para birimi (`₺`) ve Material diyalog yerelleştirmesi |
| `image_picker` | Arıza, duyuru ve ikinci el ilanlarına en fazla 3 fotoğraf yükleme (bayt tabanlı, Web+Mobil uyumlu) |
| `url_launcher` | Yurt ve mekan koordinatlarını harita uygulamasında açma ve danışma telefonunu arama |
| `share_plus` | Yurt açık adresi ve konum bağlantısını WhatsApp/SMS ile paylaşma |
| `uuid` | Yüklenen görsellerde çakışmasız benzersiz dosya adları üretme |

> **Önemli Teknik Not (`pubspec.yaml`):** Windows üzerinde Türkçe karakterli proje yollarında `objective_c` native asset derleme sorununu önlemek amacıyla `dependency_overrides` altında `path_provider_foundation: 2.4.1` sabitlenmiştir. Android Gradle derlemesinde ise `android/gradle.properties` dosyasında `android.overridePathCheck=true` ve `kotlin.incremental=false` ayarları tanımlıdır.

---

## 4. Çift Modlu Veri Katmanı Tasarımı (`AppConfig`)

```dart
class AppConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
```

- **Canlı Mod:** `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` parametreleri verildiğinde tüm Repository çağrıları doğrudan Supabase bulut servisine gider.
- **Önizleme / Demo Modu:** Yapılandırma eksikse `LoginScreen` açılır; ekranın altındaki önizleme kartından Öğrenci, Yurt Memuru veya Sistem Yöneticisi paneli `DemoBackend` ile yerel bellekte test edilebilir. Demo modunda `isDemo` aktif olduğu sürece hiçbir ekran doğrudan `Supabase.instance.client` nesnesine erişmez.

---

## 5. Durum ve Hata Yönetimi Standartları

- **Veri Yükleme:** Tüm `FutureProvider` / `StreamProvider` çıktıları `AsyncView<T>` ile sarmalanır; yüklenirken `CircularProgressIndicator`, hatada Türkçe mesaj + `Tekrar dene` butonu gösterilir.
- **Kullanıcı Aksiyonları:** Tüm yazma/silme çağrıları `run(context, () => ..., success: ...)` yardımcısıyla çalıştırılır; `PostgrestException`, `AuthException` ve `StorageException` mesajları `errorMessage()` ile kullanıcı dostu `SnackBar` olarak gösterilir.
- **Yıkıcı İşlemler:** Silme, çıkış, makine boşaltma, becayiş tamamlama ve ilan kaldırma işlemlerinde `confirm()` onay penceresi zorunludur.
- **Riverpod Aile Anahtarı:** `profilesByIdsProvider` ve `swapListingsByIds` gibi çoklu kimlik sorguları Dart liste referans eşitsizliğinden kaçınmak için `idsKey()` ile sıralı virgül-ayrılmış `String` anahtar kullanır.
