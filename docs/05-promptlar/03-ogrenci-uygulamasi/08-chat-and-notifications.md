# Prompt 08 — Uygulama İçi Sohbet ve Bildirim Merkezi

- **Sıra:** 8 / 13
- **Bağımlılık:** `02-database-implementation.md`, `03-authentication-and-roles.md`
- **Hedef Dosyalar:** `lib/features/modules/chat_screens.dart`, `lib/features/modules/notifications_screen.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** için gerçek zamanlı sohbet (`chat_screens.dart`) ve bildirim merkezi (`notifications_screen.dart`) ekranlarını oluştur.

### 1. Sohbet Ekranları (`chat_screens.dart`)
- **`ConversationsScreen`:** `conversationsProvider` ile kullanıcının üyesi olduğu birebir ve grup sohbetlerini listele; tür etiketi (`Becayiş` / `Kargo` / `İlan`), grup/birebir ikonu ve `timeAgo` zamanı.
- **`ChatScreen(conversationId, title)`:**
  - Üstte kayısı renkli güvenlik bilgi bandı: *"Güvenliğin için kişisel bilgilerini (telefon, adres) yalnızca güvendiğin kişilerle paylaş."*
  - `messagesProvider(conversationId)` (`supabase_realtime` stream) ile canlı mesaj listesi (`reverse: true`).
  - Kullanıcının kendi mesajları sağda teal balonda, diğer öğrencilerin mesajları solda beyaz/kart balonda ve gönderen adıyla görünür (`profilesByIdsProvider`).
  - Alt kısımda mesaj yazma alanı (`TextInputAction.send`) ve gönder butonu; engellenen kullanıcı sunucu tetikleyicisi (`check_message_sender`) tarafından reddedilir.

### 2. Bildirim Merkezi (`notifications_screen.dart`)
- `notificationsProvider` ile son 100 bildirimi listele; okunmamışlar hafif teal arka plan ve kalın başlıkla ayırt edilir.
- Bildirim türüne göre ikon seç (`announcement`, `ticket`/`staff_ticket`, `swap`, `laundry`, `post`).
- Ekran açıldıktan 2 saniye sonra `coreRepo.markAllRead()` çağrılarak okunmamış rozeti temizlenir.
- `RefreshIndicator` ve `EmptyState` desteklenir.
````
