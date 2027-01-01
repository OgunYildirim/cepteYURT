# PDD Entegrasyon Promptu — `RealtimeAndStorage.md` (Canlı Dinleyiciler ve SS Storage)

## Amaç
Sohbet, okunmamış mesaj rozeti, çamaşırhane durumu ve moderasyon ekran görüntüsü (SS) yüklemelerinin Supabase Realtime ve Storage üzerinden güvenli biçimde çalışmasını sağlamak.

## PDD Promptu
```text
Supabase Realtime ve Storage entegrasyonunu şu şekilde yapılandır:

1. **Realtime Kanalları:**
   - **Sohbet & Okunmamış Rozet:** Yeni mesaj geldiğinde hem sohbet ekranı hem de Meydan sağ üst köşesindeki sohbet ikonu bildirim rozeti anlık güncellenir; mesaj okunduğunda rozet kaybolur ve mesaj okundu bilgisi işlenir.
   - **Çamaşırhane:** Makine durumu değiştiğinde (`Boş` ↔ `Çalışıyor` ↔ `Arızalı`) aynı yurttaki tüm öğrencilerin ekranı anlık güncellenir.
   - **Admin Şikayet Akışı:** Forum, Mezat, Mekan, Sohbet ve eFootball'dan gelen tüm şikayetler Admin paneline canlı düşer.

2. **Storage (Şikayet & İtiraz Ekran Görüntüleri):**
   - `evidence-screenshots` (veya ilgili şikayet bucket'ı) üzerinden yalnızca görsel formatları (`png`, `jpg`, `jpeg`, `webp`) ve boyut sınırı kontrol edilerek yükleme yapılır.
   - Genel şikayetlerde SS yükleme isteğe bağlıdır (altında *"Şikayetinizin sonuçlanabilirliği açısından SS yüklemeniz önerilir"* yazar); eFootball zıt oy ve maç itirazlarında ise **zorunludur**.
```

## İlgili Referanslar
- `Rules/ModerationAndUgcRules.md`
- `Screens/ChatScreen.md`
- `Screens/EfootballScreen.md`
