# cepteYURT — Malatya Yurt Öğrencileri Mobil Platformu

Malatya’daki **7 üniversite yurdunda** barınan öğrenciler ile yurt yönetimi arasındaki süreçleri tek mobil istemcide toplayan, ancak **hem arayüz hem de veritabanı yetki düzeyinde** resmi işlemleri ve öğrenci topluluk alanlarını kesin çizgilerle ayıran **İki Bölgeli** Flutter & Supabase mobil platformu.

> Bu proje **PDD (Prompt Driven Development)** yaklaşımıyla dokümante edilmiştir. Tüm gereksinimler, veri modeli, ekran envanteri, yetkilendirme kuralları ve tekrarlanabilir yapay zekâ prompt’ları anlamlı klasörlere ayrılmış olarak **[`docs/00-BASLA-BURADAN.md`](docs/00-BASLA-BURADAN.md)** altında yer almaktadır.

---

## Kapsanan Yurtlar (7 Yurt — 3 Kız, 4 Erkek)

1. **Eşref Bitlis Kız Öğrenci Yurdu** (`kiz`)
2. **Malatya Kız Öğrenci Yurdu** (`kiz`)
3. **Gözde Kız Öğrenci Yurdu** (`kiz`)
4. **İlhan Akıncı Erkek Öğrenci Yurdu** (`erkek`)
5. **Beydağı A Blok Erkek Öğrenci Yurdu** (`erkek`)
6. **Beydağı B Blok Erkek Öğrenci Yurdu** (`erkek`)
7. **Battalgazi Erkek Öğrenci Yurdu** (`erkek`)

---

## Üç Ayrı Rol ve İzole Arayüzler

| Rol | Giriş Ekranı | Panel | Erişim Kapsamı |
| --- | --- | --- | --- |
| **Doğrulanmış Öğrenci** | `LoginScreen` (`.edu.tr` + 6 haneli OTP) | `StudentShell` (4 sekme) | Ana Sayfa, 18 modüllü Hizmetler Kataloğu, Öğrenci Meydanı (sosyal alan), Profil & Taleplerim |
| **Yurt Memuru** | `StaffLoginScreen` (sadece davetli hesap) | `StaffShell` (3 sekme) | Yalnızca görevli olduğu yurdun *Gelen Talepler*, *Duyuru & Tesis (çamaşır makineleri)* ve *Yemek & Kantin* ekranları; sosyal alanlara erişimi kapalı |
| **Sistem Yöneticisi** | `StaffLoginScreen` (sadece davetli hesap) | `AdminShell` (4 sekme) | Tüm 7 yurt için *Genel Bakış & İstatistik*, *Yurtlar & Kapasite*, *Kullanıcı & Rol Yönetimi (`staff_invites`)* ve *Moderasyon* |

---

## Teknoloji Yığını

- **İstemci:** Flutter 3 / Dart 3 (`flutter_riverpod`, `supabase_flutter`, `intl`, `image_picker`, `url_launcher`, `share_plus`, `uuid`)
- **Arka Uç & Veritabanı:** Supabase (PostgreSQL — **33 tablo**, Row Level Security / RLS, RPC fonksiyonları, Realtime WebSocket, Storage, `pg_cron`)
- **Önizleme / Demo Modu:** Canlı Supabase anahtarı verilmeden çalıştırıldığında üç ayrı paneli (Öğrenci, Yurt Memuru, Sistem Yöneticisi) ve 7 yurdu yerel `DemoBackend` verileriyle inceleme imkânı sunar.

---

## PDD Dokümantasyon Yapısı

Detaylı indeks ve izlenebilirlik matrisi için: **[`docs/00-BASLA-BURADAN.md`](docs/00-BASLA-BURADAN.md)**

```text
docs/
├── 00-BASLA-BURADAN.md
├── 01-analiz-ve-gereksinimler/
├── 02-mimari-ve-veritabani/
├── 03-tasarim-ve-arayuz/
├── 04-moduller/
│   ├── kimlik-ve-roller/
│   ├── ogrenci-paneli/
│   └── yonetim-panelleri/
└── 05-promptlar/
    ├── 01-kurulum-ve-veritabani/
    ├── 02-kimlik-ve-roller/
    ├── 03-ogrenci-uygulamasi/
    ├── 04-memur-ve-yonetici-panelleri/
    └── 05-iyilestirme-ve-test/
```

---

## Veritabanı Kurulumu (Supabase)

`supabase/` klasöründeki SQL dosyalarını Supabase SQL Editor üzerinden sırayla çalıştırın:

1. `supabase/migrations/0001_schema.sql` — 33 tablo, enum tipleri, kısıtlar ve indeksler
2. `supabase/migrations/0002_logic.sql` — `.edu.tr` alan adı doğrulama tetikleyicileri, çapraz becayiş eşleşmesi, çamaşırhane/bilet/topluluk RPC’leri ve görünümler
3. `supabase/migrations/0003_rls_storage.sql` — Row Level Security (RLS) politikaları, Storage kovaları, Realtime yayını ve `pg_cron` görevleri
4. `supabase/seed.sql` — Malatya’daki 7 yurt, bloklar, kantin, ulaşım ve mekan başlangıç verileri

---

## Çalıştırma

### 1. Önizleme / Demo Modu (Ek kurulum gerektirmez)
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
