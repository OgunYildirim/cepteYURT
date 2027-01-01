# Modules / ChatAndNotifications / base.md

## Modül Amacı
Mezat, Becayiş ve Topluluk ilanlarına bağlı gerçek zamanlı 1-1 sohbet (`ConversationsScreen`, `ChatScreen`), canlı okunmamış mesaj rozeti ve FCM destekli Bildirim Merkezi (`NotificationsScreen`).

## PDD Temel Promptu
```text
Sohbet ve Bildirim modülünü şu şekilde oluştur:
1. **Sohbetlerim & Canlı Okunmamış Takibi:**
   - `chatReadMapProvider` (`SharedPreferences`) + `watchMessageEvents()` (`messages` stream) ile okunmamış mesaj sayısı canlı hesaplanır.
   - Meydan sağ üstündeki `Sohbetlerim` ikonu üzerinde okunmamış mesaj varken kırmızı `Badge` görünür; mesajlar okununca kaybolur.
   - `ConversationsScreen` listesinde okunmamış sohbetler en üstte, kırmızı vurgu ve `N yeni` rozetiyle; okunan sohbetler `Okundu` çift tikiyle gösterilir.
2. **Sohbet Ekranı (`ChatScreen`):** Tek desenli `AuraHeader` içinde solda `BackButton`, kategori rozeti (`Mezat` / `Becayiş` vb.), başlık, güvenlik uyarısı, sağda `İlana Git →` ve şikayet/engelleme menüsü (`⋮`).
3. **Bildirimler (`NotificationsScreen` & FCM):** `send-push` Edge Function + `PushNotificationService` ile uygulama kapalıyken bildirim; tekil silme, tümünü okundu işaretleme ve yemek/turnuva/forum/duyuru bildirimleri.
```

## Kapsam Dışı
- Öğrenciler arasında herkese açık genel grup sohbet odaları veya sesli/görüntülü arama özelliği bulunmaz; sohbetler yalnızca ilan/eşleşme bağlamında birebirdir.
- Admin hesabı engellenemez (`blocked_users` kapsamı dışındadır).
- Sohbet üst alanında düz isim çubuğu kullanılmaz; geri butonu solda, desenli Aura başlık kartı en üstte yer alır.
