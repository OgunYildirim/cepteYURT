# Prompt 21 — Meydan Revizesi, Tam Koyu Mod Kontrastı, MOTAŞ Ön Yükleme ve Performans Optimizasyonu

- **Sıra:** 21
- **Bağımlılık:** `15-motas-live-transport-and-gps.md`, `16-mezat-competitions-and-ux-refinements.md`, `13-testing-and-verification.md`
- **Hedef Dosyalar:** `lib/features/square/square_screen.dart`, `lib/features/modules.dart`, `lib/features/modules/chat_screens.dart`, `lib/core/core.dart`, `lib/core/transport_preload_service.dart`, `lib/features/shell/student_shell.dart`, `lib/features/modules/transport_screen.dart`, `lib/features/modules/motas_live_service.dart`, `lib/features/modules/forum_screens.dart`, `lib/features/modules/mezat_screens.dart`, `lib/main.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak Öğrenci Meydanı düzenini sadeleştir, koyu mod okunabilirliğini tüm modüllerde garanti altına al ve Flutter açılış/ağ/render performansını optimize et.

### 1. Öğrenci Meydanı, Sohbetlerim ve Tam Koyu Mod Desteği
- `SquareScreen` & `modules.dart`: **Yurt İçi Yetenek & Destek** modülünü kaldır; Meydan sıralamasını **`Toplu Forum` → `Mezat` → `Mekan`** şeklinde düzenle.
- `ChatScreens` (`Sohbetlerim`): Sağ üstteki sohbet listesinde her sohbetin hangi modüle ait olduğunu (`Mezat`, `Kargo`, `Becayiş` vb.) gösteren belirgin kategori rozetleri ekle.
- **Koyu Mod Kontrastı:** `core.dart` (`Pill`, `mutedTextColor`), `SquareScreen` üst açıklamaları, `Sohbetlerim` listesi ve tüm alt modül ekranlarındaki koyu zeminde siyah kalan metinleri tema uyumlu okunaklı renklere çevir.

### 2. MOTAŞ Sıfır Beklemeli Ön Yükleme (`TransportPreloadService`)
- `StudentShell` içinde görünmez `1×1` `MotasLiveGpsCard` ön ısıtıcısı çalıştırarak `liveArrivals` ve `liveVehicles` verilerini uygulama açılır açılmaz `TransportPreloadService` belleğinde hazırla.
- Kullanıcı Ulaşım sekmesine bastığında yükleme ekranı göstermeden ilk karede canlı verileri çiz; arka planda sessizce güncellemeye devam et.

### 3. Performans, Ağ ve Render Optimizasyonu
- `main.dart`: Başlangıç servislerini `Future.wait` ile paralelleştir, `PushNotificationService.init()` çağrısını `unawaited` ile UI çizimini bloklamayacak şekilde çalıştır.
- `motas_live_service.dart`: Eşzamanlı tekrarlayan canlı veri isteklerini birleştiren **in-flight request deduplication** ekle.
- `core.dart`: Düz spinner yerine arayüze uyumlu `_AuraSkeletonLoading` iskelet/shimmer yükleme bileşenini kullan.
- Ağ görsellerinde bellek şişmesini önlemek için `Image.network(..., cacheWidth: ...)` uygula; `forum_screens.dart` ve `mezat_screens.dart` arama alanlarına **280 ms debounce** ekle.
- Doğrulama: `dart analyze` sıfır uyarı/hata ve `flutter test --no-pub` **65/65** testin tamamı geçsin.
````
