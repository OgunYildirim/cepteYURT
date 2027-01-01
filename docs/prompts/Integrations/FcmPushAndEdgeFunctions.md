# PDD Entegrasyon Promptu — `FcmPushAndEdgeFunctions.md` (FCM Push ve Edge Functions)

## Amaç
Uygulama kapalıyken veya arka plandayken öğrencilere yemek, sohbet, forum yanıtı, turnuva ve yönetici duyurularının gerçek zamanlı push bildirimi olarak ulaşmasını sağlamak.

## PDD Promptu
```text
Firebase Cloud Messaging (FCM) ve Supabase Edge Functions (`send-push`) entegrasyonunu şu şekilde kur:

1. **Token ve İzin Yönetimi (`PushNotificationService`):**
   - Öğrenci giriş yaptığında FCM token alınır ve `profiles.fcm_token` alanına kaydedilir.
   - Android bildirim ikonu özel `cepteYURT` ikonu olarak ayarlanır.

2. **Otomatik ve Olay Bazlı Tetikleyiciler:**
   - **Yemekhane Cron:** Sabah `07:15` ve akşam `15:50` saatlerinde günün menüsü hatırlatması (`pg_cron` → `send-push`).
   - **Sohbet & Forum:** Yeni birebir mesaj, forum yorumu veya alt yanıt geldiğinde ilgili kullanıcıya push + uygulama içi bildirim gider.
   - **eFootball Turnuvası:** 1. Tur (`D+1`) veya Admin'in başlattığı sonraki tur eşleşmesi hazır olduğunda maç tarihini içeren bildirim gider.
   - **Admin Duyuruları:** Admin panelinden tüm yurda veya seçili yurda duyuru yayınlandığında anlık push gönderilir.

3. **Bildirim Merkezi:**
   - Kullanıcı tüm bildirimleri listeleyebilir, tek tek silebilir veya "Tümünü Okundu İşaretle" aksiyonunu kullanabilir.
```

## İlgili Referanslar
- `Modules/ChatAndNotifications/base.md`
- `Modules/Admin/base.md`
