# Modules / ChatAndNotifications / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Sohbet ve Bildirim modülü için güvenlik kurallarını uygula:
1. **Mesajlaşma & Engelleme:** Engellenen kullanıcıların (`user_blocks`) mesajları sohbet akışından gizlenir ve yeni mesaj atmaları engellenir; `guardTrustAction` ile `trust_score <= 50` olan kullanıcılar mesaj gönderemez.
2. **Sohbet / İlan Şikayeti:** `ChatScreen` sağ üst menüsünden hem ilgili ilan hem de karşı kullanıcı/sohbet SS + sebep ile şikayet edilebilir; Admin `Gelen Talepler -> Şikayet` sekmesine düşer.
3. **Bildirim İzolasyonu:** `notifications` tablosunda kullanıcı yalnızca kendi `user_id` kayıtlarını okuyabilir, güncelleyebilir ve silebilir.
```
