# Rules / ModerationAndUgcRules — UGC, Şikayet & Moderasyon Kuralları

## Detaylı PDD Promptu
```text
Kullanıcı tarafından üretilen tüm içeriklerde (UGC) moderasyon, şikayet ve engelleme kurallarını şu şekilde uygula:

1. **Şikayet Akışı (`reportDialog`):**
   - Forum başlıkları, forum yorumları/yanıtları, Mezat ilanları, Mekan önerileri, Yemekhane yorumları, Becayiş/Topluluk ilanları ve 1-1 sohbetler/kullanıcılar şikayet edilebilir.
   - Şikayet sebebine ek olarak isteğe bağlı ekran görüntüsü (SS) yüklenebilir (`0018_report_screenshots.sql`); eFootball itiraz ve sahte oda kodu şikayetlerinde SS **zorunludur**.
   - Aynı içerik **3 farklı kullanıcıdan** şikayet aldığında otomatik moderasyonla yayından kaldırılır (`0004_ugc_account_delete.sql`).

2. **Admin Moderasyon Merkezi (`AdminShell -> Gelen Talepler -> Şikayet`):**
   - Her şikayette hem **Şikayet Eden** hem de hedefin sahibi (**Şikayet Edilen**) güven skorlarıyla birlikte Admin'e gösterilir (`moderationReports`).
   - Admin içeriği kaldırabilir, şikayeti kapatabilir veya her iki taraftan haksız olana güven skoru cezası verebilir.

3. **Engelleme (`Engellenen Kullanıcılar`):**
   - Sol Drawer menüsündeki `Engellenen Kullanıcılar` ekranından engellenen kişiler listelenebilir, kanıtlı şikayet edilebilir veya engeli kaldırılabilir.
   - Admin hesapları ve Admin sponsorlu/reklam mekanları kesinlikle engellenemez.
```
