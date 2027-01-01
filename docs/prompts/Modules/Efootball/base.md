# Modules / Efootball / base.md

## Modül Amacı
1v1 eleme usulü eFootball Mobile Turnuvası (`EfootballTournamentScreen`, `AdminEfootballScreen`, `EfootballNotifier`); tur takvimi, saat pazarlığı, oda kodu, SS zorunlu itirazlar, atomik Supabase kilidi ve kalıcı şampiyonlar.

## PDD Temel Promptu
```text
eFootball turnuva sistemini şu kurallarla oluştur:
1. **Katılım & İptal:** Güven Skoru > 50 olan öğrenciler `gamerTag` ile ücretsiz başvurur; eşleşme başlamadan `Başvurumu İptal Et` yapabilir. Admin kayıt açıkken `Mevcut Katılımcılarla Başlat` diyebilir.
2. **Tur Takvimi:** 1. Tur daima `D + 1` gününe atanır; sonraki turlar önceki turdaki tüm maç ve itirazlar bitince Admin tarafından `Bugün` (00:00 sonrası) veya `Yarın` olarak başlatılır ve oyunculara push bildirim gider.
3. **Maç Akışı:** 3 saat önerisi + 1 karşı teklif (`22:00`'de `23:30` ataması) -> 8 haneli oda kodu (10 dk içinde kurulmazsa hükmen; kurulursa misafir **zorunlu SS** ile `Oda Geçersiz` itirazı açabilir) -> karşılıklı onaylı max 1 tekrar maç -> `10–50 dk` oylama penceresi -> zıt sonuçta **zorunlu SS**.
4. **Eleme Ağacı & Şampiyonlar:** `InteractiveViewer` içinde `boundaryMargin: EdgeInsets.zero` ve `minScale: fitScale` ile simetrik `FİNAL YOLU`; final bittiğinde 1. olan şampiyon `@gamerTag` olarak kalıcı `Daha Önceki Turnuva Kazananları` listesine (`EfChampionRecord`) ve Admin `Kazananlar` sekmesine kaydedilir.
```

## Kapsam Dışı
- İlk fazda online giriş ücreti tahsilatı veya ödeme geçidi entegrasyonu bulunmaz (ücretsiz katılım akışı esas alınır).
- Maç saatini veya turnuvayı manuel sıfırlama/tekrar oynatma gibi kural dışı akışlar yer almaz; saat aralığı `20:00 – 00:00` (anlaşılamazsa `23:30`) sabittir.
- Zıt oy veya itiraz durumlarında ekran görüntüsü (SS) yüklemeden bildirim gönderilmesine izin verilmez.
- Aynı `gamerTag` ile ikinci bir hesabın turnuvaya katılmasına izin verilmez.
