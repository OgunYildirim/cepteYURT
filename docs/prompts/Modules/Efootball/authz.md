# Modules / Efootball / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
eFootball modülü için güvenlik, eşzamanlılık ve yaptırım kurallarını uygula:
1. **Atomik Eşzamanlılık (`0022_efootball_concurrency_and_rounds.sql`):** `efootball_tournaments` tablosundaki `version` sütunu ve `save_efootball_tournament_atomic` (`SELECT ... FOR UPDATE`) RPC'si ile eşzamanlı yazmalarda çakışma önlenir.
2. **Zorunlu SS & Güven Skoru:** Sahte oda kodu itirazı, zıt sonuç ve rakip şikayetlerinde ekran görüntüsü (SS) zorunludur. Admin panelinde her itiraz/şikayet için hem şikayet edilene hem asılsız şikayetçiye esnek güven skoru yaptırımı (`showAdminTrustScoreSheet`) uygulanabilir.
3. **Katılımcı Denetimi:** Kayıtlar açıkken Admin sahte/troll `gamerTag` sahiplerini çıkarabilir; eski `Yarışma Odası & Kazananlar` ve `YAKINDA -> ÜCRETLİ` etiketleri kaldırılmıştır.
```
