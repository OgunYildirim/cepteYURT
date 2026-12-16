# Modül: Uygulama İçi Sohbet ve Bildirim Merkezi (`notifications-and-chat`)

- **Amaç:** Becayiş, kargo teslimat kodu ve topluluk ilanlarının kişisel telefon numarası paylaşılmadan güvenli biçimde yürütülmesini; duyuru, bilet ve eşleşme uyarılarının tek merkezden izlenmesini sağlamak.
- **İlgili Dosyalar:** `lib/features/modules/chat_screens.dart`, `lib/features/modules/notifications_screen.dart`.
- **Veritabanı Nesneleri:** `conversations`, `conversation_members`, `messages`, `notifications`, `device_tokens`, `ensure_pair_conversation`, `ensure_group_conversation`, `check_message_sender`, `notify()`.
- **İş Kuralları:**
  1. `ensure_pair_conversation` (becayiş, kargo, ikinci el, ödünç, yetenek) ve `ensure_group_conversation` (oyun, yol arkadaşı, ortak sipariş) yalnızca sunucu tarafı `SECURITY DEFINER` RPC’ler içinden çağrılır; doğrudan istemci erişimine kapalıdır.
  2. `messages` ekleme/okuma yalnızca sohbet üyelerine açıktır; `is_blocked = true` kullanıcı yazamaz.
  3. `ChatScreen` üstte kişisel bilgi paylaşım güvenlik uyarısı gösterir ve `reverse: true` `ListView` ile canlı WebSocket akışı dinler.
  4. `notify()` fonksiyonu `profiles.notification_prefs` tercihlerini kontrol ederek (`announcements`, `tickets`, `swaps`, `meal_reminder`) bildirim üretir.
  5. `NotificationsScreen` açıldığında 2 saniye sonra okunmamış bildirimleri okundu işaretler; okunmamış rozet Ana Sayfa zil ikonunda canlı güncellenir.
- **Test Senaryoları:** Üye olmayan kullanıcı sohbet mesajını görememeli; bildirim tercihi kapalıysa ilgili bildirim oluşturulmamalı.
