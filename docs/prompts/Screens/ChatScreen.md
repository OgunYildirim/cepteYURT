# PDD Ekran Promptu — `ChatScreen` (Sohbet Listesi ve Birebir Mesajlaşma)

## Amaç
Mezat, Becayiş ve Yol Arkadaşı modülleri üzerinden başlayan öğrenci sohbetlerini modern, şık ve okunmamış bildirim takipli biçimde yönetmek.

## Ekran Yapısı
- **Üst Alan (Header) Revizyonu:**
  - Eski düz isim yazan üst çubuk kaldırılmıştır; en üstte şık desenli Aura başlık kartı yer alır, solunda geri dönme (`←`) butonu, sağında `⋮` aksiyon menüsü (`İlanı Şikayet Et`, `Kullanıcıyı / Sohbeti Şikayet Et`, `Kullanıcıyı Engelle`) bulunur.
  - Başlık kartında ilan türü (`Mezat` vb.) ve `İlana Git →` kısayolu ile güvenlik uyarısı yer alır.
- **Mesaj Balonları ve Okundu Durumu:**
  - Gönderilen mesajlar sağda altın/kum tonlu balonda, gelen mesajlar solda koyu kartta saat bilgisiyle gösterilir.
  - Okunmamış mesajlar listede ve Meydan sağ üst sohbet ikonunda rozetle belirtilir; sohbet açılıp okunduğunda rozet ve okunmamış durumu otomatik temizlenir.
- **Engelleme ve Şikayet:**
  - Admin hesabı engellenemez.
  - Engellenen kullanıcı sohbetten çıkarılır ve Sol Çekmece → `Engellenen Kullanıcılar` listesinde yönetilir.

## İlgili Referanslar
- `Modules/ChatAndNotifications/base.md`
- `Modules/ChatAndNotifications/authz.md`
- `Rules/ModerationAndUgcRules.md`
