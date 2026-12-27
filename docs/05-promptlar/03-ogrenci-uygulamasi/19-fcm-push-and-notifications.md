# Prompt 19 — Gerçek FCM Push Bildirimleri, Bildirim Merkezi ve Forum Yanıtları

- **Sıra:** 19
- **Bağımlılık:** `17-admin-content-notifications-and-places.md`, `18-efootball-tournament-and-admin.md`
- **Hedef Dosyalar:** `supabase/migrations/0011_fcm_tokens.sql`, `supabase/migrations/0012_user_notifications_suite.sql`, `supabase/migrations/0013_admin_notifications_suite.sql`, `supabase/functions/send-push/index.ts`, `lib/core/push_notification_service.dart`, `android/app/google-services.json`, `android/app/src/main/res/values/colors.xml`, `lib/features/notifications/notifications_screen.dart`, `lib/features/modules/forum_screens.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak uygulama kapalıyken dahi çalışan gerçek **Firebase Cloud Messaging (FCM)** push bildirim altyapısını kur, öğrenci ve yönetici bildirim senaryolarını Supabase tetikleyicileriyle otomatikleştir, Bildirim Ekranını profesyonelleştir ve Forum yorumlarına yanıt verme özelliğini ekle.

### 1. FCM Push Altyapısı (`0011_fcm_tokens.sql`, `send-push/index.ts`, `PushNotificationService`)
- `public.fcm_tokens` tablosunu oluştur (`user_id`, `token`, `platform`, `updated_at`, RLS kendi kaydı üzerinde CRUD).
- `lib/core/push_notification_service.dart`:
  - `PushNotificationService.init()` ile FCM izni al, token’ı `fcm_tokens` tablosuna kaydet ve `onTokenRefresh` ile güncel tut.
  - Ön plan (`onMessage`) ve arka plan (`onBackgroundMessage`) bildirimlerini `ic_stat_cepteyurt` ikonu ve `colors.xml` (`notification_accent_color` = `#1F6E75`) vurgusuyla göster.
- `supabase/functions/send-push/index.ts`:
  - `notifications` tablosuna `INSERT` olduğunda Database Webhook üzerinden tetiklenen Deno Edge Function’ı yaz; Firebase Service Account JSON anahtarıyla OAuth2 JWT üretip FCM HTTP v1 API’ye gönder.

### 2. Kullanıcı & Admin Bildirim Senaryoları (`0012`, `0013`)
- **Yemek Menüsü Cron:** `pg_cron` ile her gün **07:15** (Kahvaltı) ve **15:50** (Akşam Yemeği) saatlerinde tek seferlik (çift gönderimi önleyen tekil kontrolle) menü bildirimi gönder.
- **Topluluk & Turnuva:**
  - Açılan forum başlığına yorum geldiğinde, yoruma yanıt yazıldığında veya yorum beğeni aldığında bildirim üret.
  - Mezat ve Becayiş mesaj/teklif hareketleri ile eFootball turnuva açılışı, eşleşme başlangıcı ve maç saati bildirimi gönder.
- **Yönetim Duyurusu:** Admin panelinden gönderilen duyurular `📣 Yönetim Duyurusu` başlığıyla hem uygulama içine hem push olarak iletilsin.

### 3. Bildirim Ekranı ve Forum İyileştirmeleri
- `NotificationsScreen`: Tekil bildirim silme ve **"Tümünü Okundu İşaretle"** aksiyonlarını ekle.
- `ForumScreens`: Yeni form açarken kullanıcıya **Güven Skoru** uyarısı göster; mevcut forum yorumlarına **alt yanıt (reply)** yazabilme desteği ekle.
````
