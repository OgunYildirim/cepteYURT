# PDD Ekran Promptu — `MealsScreen` (GSB Yemek Menüsü ve Değerlendirme)

## Amaç
Öğrencilerin günlük/haftalık kahvaltı ve akşam yemeği menülerini okunaklı biçimde görüntülemesini, yemeklere puan/yorum yapmasını ve uygunsuz yorumları şikayet edebilmesini sağlamak.

## Görsel ve İşlevsel Tasarım
- **Tarih Seçici Şerit:**
  - Seçili tarih ve tarih etiketleri koyu/açık Aura temasında yüksek kontrastlı ve okunaklı renkte (beyaz üstüne beyaz veya düşük kontrastlı renkler kesinlikle kullanılmaz) tasarlanır.
- **Öğün Kartları (`Kahvaltı` / `Akşam Yemeği`):**
  - Ana yemek, yardımcı yemek, çorba/ekstra ve kalori/saat bilgisi.
  - Yemek beğenme/puanlama ve yorum yapma alanı.
- **Güven Skoru ve Moderasyon Kısıtı:**
  - `trust_score <= 50` olan kullanıcılar yemek yorumu yapamaz; yalnızca okuyucu modunda kalır ve kısıtlama sebebini görür.
  - Uygunsuz yemek yorumları ekran görüntüsü (isteğe bağlı ama önerilen) ve sebep ile şikayet edilebilir.

## İlgili Referanslar
- `Modules/Meals/base.md`
- `Modules/Meals/authz.md`
- `Rules/TrustScoreRules.md`
