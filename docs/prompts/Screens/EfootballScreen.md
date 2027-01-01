# PDD Ekran Promptu — `EfootballScreen` (eFootball 1v1 Eleme Turnuvası)

## Amaç
64 kişiye kadar (veya adminin başlattığı mevcut katılımcılarla) ilerleyen, atomik kilitli, kör oylamalı ve zorunlu ekran görüntülü itiraz mekanizmalı profesyonel turnuva ekranını tanımlamak.

## Sekmeler (3 Sekme)
1. **GENEL:**
   - Ödül havuzu, ücretsiz katılım/eleme usulü/`1v1`/`20:00 - 00:00` rozetleri.
   - Kontenjan barı (`X / 64 OYUNCU`).
   - "KAÇIRMA!" kurallar özeti ve `Tüm Kuralları Gör` butonu.
   - Turnuvaya Katıl (`gamerTag` girişi, `trust_score > 50` şartı) veya kayıt açıkken `Başvurumu İptal Et`.
   - **Önceki Turnuva Kazananları:** Geçmiş turnuvaların 1. olan oyuncularının `gamerTag` arşivi.
2. **EŞLEŞMELER (Bracket):**
   - Yatay/dikey kaydırılabilir eleme ağacı.
   - **Dokunma/Kaydırma Kuralı:** En sola kaydırınca sağa, en sağa kaydırınca sola atlama (overscroll/jump) hatası olmadan akıcı ve sınır kontrollü yatay kaydırma.
3. **MAÇIM:**
   - Aktif eşleşme tarihi (1. tur `D+1`, sonraki turlar admin onaylı aynı gün), saat önerisi (`20:00 - 00:00`, anlaşılamazsa `23:30`).
   - 8 haneli oda kodu girişi (`10-15 dk`, moral `Mükemmel`, `Uzatma & Penaltı AÇIK`).
   - **Kör Oylama ve Zorunlu SS:** Maçtan 10 dk sonra açılır, 40 dk sürer. İki taraf zıt sonuç seçerse veya itiraz/şikayet açılırsa maç sonu skor / oda SS'i yüklemek **zorunludur**.

## İlgili Referanslar
- `Modules/Efootball/base.md`
- `Modules/Efootball/authz.md`
- `Rules/PerformanceAndConcurrencyRules.md`
