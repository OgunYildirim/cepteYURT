# Prompt 01 — Proje Kurulumu, Tema, Yardımcılar ve Veri Modelleri

- **Sıra:** 1 / 13
- **Bağımlılık:** `00-master-context.md`
- **Hedef Dosyalar:** `pubspec.yaml`, `lib/core/core.dart`, `lib/models/models.dart`, `lib/data/demo_backend.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** Flutter projesinin çekirdek altyapısını, temasını ve tüm veri modellerini oluştur.

### 1. Amaç ve Kapsam
Proje iskeletini kurmak, bağımlılıkları tanımlamak, Material 3 açık/koyu tema ile ortak UI bileşenlerini (`lib/core/core.dart`) ve veritabanıyla birebir uyumlu tüm Dart veri modellerini (`lib/models/models.dart`) yazmak. Ayrıca canlı Supabase anahtarı olmadan tüm 3 rolün test edilebilmesi için bellek içi `DemoBackend` sınıfını hazırlamak.

### 2. Paketler (`pubspec.yaml`)
- `supabase_flutter`, `flutter_riverpod`, `intl`, `url_launcher`, `image_picker`, `uuid`, `share_plus`, `flutter_localizations` (sdk: flutter)
- `uses-material-design: true`

### 3. `lib/core/core.dart` Gereksinimleri
- `AppConfig`: `url`, `anonKey` (`String.fromEnvironment`), `bool get isConfigured`.
- `AppColors`: `primary = #0F766E`, `apricot = #F59E0B`, `official = #0F766E`, `community = #7C3AED`, `danger = #DC2626`, `success = #16A34A`.
- `buildTheme({Brightness brightness = Brightness.light})`: Material 3; açıkta `#F6F8F8` zemin / beyaz kart, koyuda `#0F172A` zemin / `#1E293B` kart; kart radius `16` ve `%6–7` ince kenarlık; `FilledButton` min yükseklik `48`, radius `12`; `InputDecoration` filled, radius `12`.
- Tarih/sayı biçimlendirme (`tr_TR`): `fmtDate`, `fmtShortDate`, `fmtDateTime`, `fmtTime`, `fmtWeekday`, `fmtPrice` (`₺`), `isoDate`, `timeAgo`, `fmtDuration`.
- Yardımcılar: `errorMessage(Object e)` (`PostgrestException`, `AuthException`, `StorageException` çözümlemesi), `toast(context, msg, {error})`, `run(context, action, {success})`, `confirm(context, title, {body, ok})`.
- Ortak widget’lar:
  - `AsyncView<T>` (loading / error + `Tekrar dene` / data)
  - `EmptyState` (ikon, mesaj, opsiyonel aksiyon butonu)
  - `SectionTitle` (başlık + opsiyonel trailing)
  - `Pill` (renkli rozet, `Flexible` + `ellipsis` overflow korumalı)
  - `VerifiedBadge` (`Icons.verified`, tooltip: `'Doğrulanmış Öğrenci'`)
  - `ChipBar<T>` (44px yatay `ChoiceChip` şeridi)
  - `statusColor(String s)` (`iletildi`, `inceleniyor`, `isleme_alindi`, `cozuldu`)

### 4. `lib/models/models.dart` Veri Modelleri (Tam Liste)
Veritabanı JSON alanlarıyla birebir eşleşen `fromJson` fabrikalarına sahip şu sınıfları ve enum’ları yaz:
- `enum UserRole { student, staff, admin }` + `roleFrom(String)`
- `Dormitory` (`id, name, type, address, district, postalCode, lat, lng, phone, nearestStop, laundryCount`, `isFemale`, `typeLabel`, `fullAddress`)
- `DormBlock` (`id, dormitoryId, name`)
- `Profile` (`id, email, role, fullName, department, classYear, dormitoryId, blockId, roomType, roomNo, pinned, leaveQuota, curfewReminder, prefs, isVerified, isBlocked`, `isStaff`, `needsSetup`, `firstName`, `roleLabel`, `pref(key)`)
- `StaffInvite` (`email, role, dormitoryId, fullName, createdAt`)
- `PublicProfile` (`id, fullName, department, classYear, isVerified`, `name`, `subtitle`)
- `Announcement` (`id, dormitoryId, title, body, category, publishedAt, imageUrl, isUrgent, isFeatured, targetBlockIds`)
- `Meal` (`id, date, kind, items, calories, note`, `kindLabel`)
- `MealStats` (`avg, count, ateIn, ateOut`, `total`, `inPct`)
- `MealRequest` (`id, body, supportCount, supportedByMe, isMine, createdAt`)
- `enum TicketStatus { iletildi, inceleniyor, islemeAlindi, cozuldu }` (db & Türkçe label)
- `Ticket` (`id, dormitoryId, kind, category, description, status, createdAt, updatedAt, blockName, roomNo, photoUrls, isAnonymous, requesterName`, `isFault`, `kindLabel`)
- `TicketEvent` (`id, status, isStaff, message, createdAt`)
- `LaundryMachine` (`id, number, status, endsAt`, `remaining`, `isDone`, `isBroken`, `isFree`)
- `CanteenItem` (`id, category, name, price, sortOrder, dormitoryId, updatedAt`)
- `TransportRoute` (`id, name, kind, direction, stopName, weekday, weekend`)
- `SwapListing`, `SwapRequest`
- `enum PostKind { secondHand, ride, groupOrder, borrow, cargo, game, skill }`
- `Post` (`id, userId, kind, dormitoryId, blockName, title, description, category, price, isFree, photoUrls, capacity, joinedCount, startsAt, expiresAt, status, payload`, `isOpen`, `remainingSlots`)
- `PostResponse`, `Conversation`, `ChatMessage`, `Place`, `LeaveEntry`, `PersonalNote`, `AppNotification`

### 5. Beklenen Doğrulama
- `dart analyze` hatasız geçmeli.
- `buildTheme` hem `light` hem `dark` modda çalışmalı.
- Tüm `fromJson` metotları null güvenli dönüşüm yapmalı.
````
