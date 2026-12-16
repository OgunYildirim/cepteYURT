# Modül: Kişisel Araçlar (`personal-tools`)

- **Amaç:** Öğrencinin yıllık izin kullanımını, yurt son giriş saati hatırlatıcısını ve kişisel notlarını yalnızca kendisine özel olarak takip etmesini sağlamak.
- **İlgili Dosyalar:** `lib/features/modules/leave_screen.dart`.
- **Veri Modelleri:** `LeaveEntry`, `PersonalNote`, `Profile` (`leaveQuota`, `curfewReminder`).
- **Veritabanı Nesneleri:** `leave_entries`, `personal_notes`, `profiles.leave_quota_days`, `profiles.curfew_reminder`.
- **İş Kuralları:**
  1. İzin kotası varsayılan `30` gün olup öğrenci dokunarak düzenleyebilir.
  2. Tarih aralığı seçici (`showDateRangePicker`, `tr_TR`) ile eklenen izinler `end_date >= start_date` kısıtına tabidir ve yıllık toplam otomatik hesaplanır.
  3. Yurt Son Giriş Saati Hatırlatıcısı (`showTimePicker`) `HH:mm` formatında profilde saklanır.
  4. Kişisel notlar CRUD destekli olup RLS ile `user_id = auth.uid()` dışındaki hiçbir kullanıcıya (admin dahil) görünmez.
- **Test Senaryoları:** 3 günlük izin eklendiğinde kalan izin sayısı 3 gün azalmalı; kota güncellendiğinde ilerleme çubuğu anında yenilenmeli.
