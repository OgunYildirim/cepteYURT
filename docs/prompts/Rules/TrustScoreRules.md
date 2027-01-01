# Rules / TrustScoreRules — Güven Skoru (Liyakat Puanı) Kuralları

## Detaylı PDD Promptu
```text
cepteYURT Liyakat / Güven Skoru kurallarını hem öğrenci hem Admin tarafında şu şekilde uygula:

1. **Başlangıç & Kısıtlama Eşiği:**
   - Her yeni öğrenci `100` güven skoru ile başlar (`0–100` aralığı).
   - Skor `50` ve altına düştüğünde kullanıcı otomatik olarak **Okuyucu Modu**na geçer: yemek yorumu, forum başlığı/yorumu, mezat ilanı, becayiş, topluluk ilanı, mekan önerisi, mesaj gönderme ve eFootball başvurusu engellenir; kullanıcıya puanının neden düştüğü ve kısıtlama sebebi açıkça gösterilir.

2. **Dinamik Admin Kararı & Geri Alma (`0019`):**
   - Ceza miktarı sabit değildir; Admin `showAdminTrustScoreSheet` üzerinden ihlalin ağırlığına göre esnek puan düşebilir veya artırabilir.
   - İkili şikayetlerde (eFootball veya Forum/Mezat/Mekan) Admin hem **Şikayet Edilen**e hem de asılsız/kötü niyetli şikayet yapan **Şikayet Eden**e ayrı ayrı puan işlemi uygulayabilir.
   - Admin yaptığı yanlış bir puan işlemini geçmiş loglardan tek dokunuşla geri alabilir (`trust_score_logs`).

3. **Bilgilendirme Uyarıları:**
   - Tüm Meydan içerik açma ekranlarında `TrustScoreWarningBanner`: *"Güven skorunu korumaya dikkat et! Kurallara aykırı paylaşımlar puanını düşürür ve paylaşım yetkini kısıtlar."*
   - Ortak `reportDialog` penceresinde: *"Bilgilendirme: Asılsız veya kötü niyetli şikayetler güven skorunu düşürür."*
```
