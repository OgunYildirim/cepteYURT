# Prompt 17 — Canlı İçerik Yönetimi, Sponsorlu Mekanlar, Bildirim & Zamanlayıcı Merkezi, Gönderilen Geçmişi ve Android Bildirim İkonu

- **Sıra:** 17
- **Bağımlılık:** `08-chat-and-notifications.md`, `10-admin-panel.md`, `11-personal-tools-and-places.md`
- **Hedef Dosyalar:** `lib/features/admin/admin_content_tab.dart`, `lib/features/admin/admin_shell.dart`, `lib/features/modules/competitions_screen.dart`, `lib/features/modules/competitions_store.dart`, `lib/features/modules/contact_screen.dart`, `lib/features/modules/places_screen.dart`, `lib/features/shell/student_shell.dart`, `lib/core/notification_service.dart`, `android/app/src/main/kotlin/tr/gov/malatyayurt/malatya_yurt/NotificationReceiver.kt`, `android/app/src/main/kotlin/tr/gov/malatyayurt/malatya_yurt/MainActivity.kt`, `android/app/src/main/res/drawable/ic_stat_cepteyurt.xml`, `supabase/migrations/0004_ugc_account_delete.sql`, `supabase/migrations/0005_notifications_admin_insert.sql`, `supabase/competitions.sql`, `supabase/contact_requests.sql`, `supabase/places_sponsored.sql`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak Yönetici (`AdminShell`) paneline canlı içerik, sponsorlu mekan, iletişim talepleri ve uçtan uca bildirim/zamanlayıcı + gönderilen bildirim takip sistemini ekle; Android sistem bildirim ikonu ve UGC güvenliğini tamamla.

### 1. Admin Canlı İçerik Yönetimi (`admin_content_tab.dart`)
`AdminShell` içinde **İçerik** sekmesi (`AdminContentTab`) ile uygulama güncellemesi gerektirmeden şunları yönet:
1. **Aylık / Günlük Yemek Menüsü:** Tek gün ekleme veya tarih|öğün|kalem|kalori biçiminde toplu aylık içe aktarma.
2. **Yarışma & Etkinlik Odası (`competitions.sql`, `competitions_store.dart`):** Şablonlar (`Kahoot`, `PES Mobile`, `Satranç`), katılım ücreti/IBAN, başvuru onaylama ve oda PIN görünürlüğünü açma.
3. **Kantin Fiyat Yönetimi:** Yurt bazlı fiyat düzenleme ve yurtlar arası kopyalama.
4. **Mekan & Reklam Yönetimi (`places_sponsored.sql`, `places_screen.dart`):** Sponsorlu/reklamlı mekan ekleme, kampanya metni ve bitiş süresi (`sponsorRemainingDays`) yönetimi.
5. **İletişim Talepleri (`contact_requests.sql`, `contact_screen.dart`, `admin_shell.dart`):** Öğrencilerin form taleplerini inceleyip yanıtla & çöz (`sendAdminNotification`).

### 2. Bildirim & Zamanlayıcı Merkezi + Gönderilen Bildirimler Widget’ı
- **Gönderim Formu (`_AdminBroadcastCard`):** Hedef seçimi (**Tüm Yurtlar** / **Tek Yurt** / **Tek Kişi**), anlık gönderim veya seçili saat/dakikaya göre **Zamanlayıcı / Yüksek Öncelikli Alarm** seçeneği (`sendBroadcastNotification`).
  - Gönderilen her satırın `data` JSON’ına `batch_id`, `scope` (`all`/`dorm`/`user`), `dorm_id`, varsa `scheduled_at` ve `is_alarm` ekle.
- **Gönderilen Bildirimler Widget’ı (`_AdminSentNotificationsCard`):**
  - Aynı gönderim panelinin altında (`_AdminBroadcastWorkspace`), yönetici tarafından gönderilmiş tüm bildirimleri (`admin_broadcast`, `reminder`, `admin_reply`) `batch_id` bazında gruplayarak kartlar halinde listele.
  - Her kartta tür rozeti (`Anlık`, `Zamanlı`, `Alarm`, `Talep Yanıtı`), okunma sayısı (`Okundu: x/N` veya tek kişide `Okundu`/`Okunmadı`), hedef (yurt adı veya alıcı ad + e-posta), gönderim ve zamanlanan saat görünsün.
  - Arama kutusu, tür filtre çipleri, **`Alıcılar (N)`** alt penceresi (alıcı bazlı okundu/bekliyor durumu) ve tek dokunuşla formu dolduran **`Şablona Al`** aksiyonu ekle.
- **Supabase RLS (`0005_notifications_admin_insert.sql`):**
  - `public.notifications` tablosunda yönetici için **`notif_admin_insert`** (`FOR INSERT WITH CHECK (public.is_admin())`) ve **`notif_admin_read`** (`FOR SELECT USING (public.is_admin())`) politikalarını tanımla.
  - Kişisel zil listesi (`CoreRepo.notifications()`) daima `.eq('user_id', uid)` ile filtrelenmeli ki admin kendi zil kutusunda başka kullanıcıların bildirimlerini görmesin.

### 3. Android Yerel Bildirim, Alarm ve Özel cepteYURT İkonu
- `android/app/src/main/res/drawable/ic_stat_cepteyurt.xml`: Android 5+ durum çubuğu kurallarına uygun, şeffaf arka planlı, tek renkli (`#FFFFFFFF`) **cepteYURT** telefon + yurt binası silüeti vektör ikonu oluştur (`R.mipmap.ic_launcher` kullanılırsa Android ikonu boş beyaz kutuya çevirir).
- `NotificationReceiver.kt` ve `MainActivity.kt`: Ortak `NotificationReceiver.buildNotification(...)` yardımcı fonksiyonunda `.setSmallIcon(R.drawable.ic_stat_cepteyurt)` ve `.setColor(0xFF1F6E75.toInt())` kullan; `NotificationReceiver` ile uygulama kapalıyken bile kurulmuş `AlarmManager` alarmlarını (`cepteyurt_alarms`) ve bildirimleri (`cepteyurt_alerts`) tetikle.
- `StudentShell`: `_subscribeIncomingNotifications` içinde Supabase Realtime ile gelen kayıtta `_seenNotifIds.add(n.id)` işaretleyerek zamanlanmış bildirimlerin `notificationsProvider` yenilemesinde erken çift tetiklenmesini önle.

### 4. UGC Güvenlik & Moderasyon (`0004_ugc_account_delete.sql`)
- `user_blocks` karşılıklı engelleme, `check_message_sender` sohbet engelleme kontrolü, 3 farklı şikayette otomatik içerik kaldırma (`on_report_auto_moderate`), `meal_comment` şikayet hedefi ve uygulama içi hesap silme akışını ekle; `concurrency_and_ugc_test.dart` ile test et.
````
