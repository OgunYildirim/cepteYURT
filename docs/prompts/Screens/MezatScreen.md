# PDD Ekran Promptu — `MezatScreen` (Öğrenci İkinci El Pazarı ve Kiralama)

## Amaç
Öğrencilerin eşya alım-satım ve kiralama ilanlarını yurt cinsiyeti/yurt filtresiyle arayıp satıcıyla güvenli sohbet başlatmasını sağlamak.

## Ekran Bileşenleri
- **Arama ve Filtreler:**
  - Ürün/anahtar kelime arama çubuğu ve detaylı filtre butonu.
  - Tür segmenti: `Tümü`, `Satılık`, `Kiralık`.
  - Yurt kapsamı filtresi (Toplu Forum ile birebir aynı şık yapı): `Tüm Yurtlar`, `Erkek Yurtları` / `Kız Yurtları`, `Sadece Yurdum`.
- **İlan Verme Butonu Kuralları:**
  - Aynı ekranda hem boş durum içinde hem de sağ altta iki adet `İlan Ver` butonu gösterilmez; tek, tutarlı ve kullanıcı odaklı bir `İlan Ver` aksiyonu sunulur.
  - İlan oluşturma formunda kimlerin görebileceği (`Tümü`, `Erkek/Kız Yurtları`, `Yurdum`) seçilir ve altında güven skoru kırmızı uyarı mesajı bulunur.
- **İlan Detayı ve Etkileşim:**
  - Gerçekçi öğrenci eşyaları (çalışma lambası, ketıl, ders kitabı, mini buzdolabı vb.), fiyat, durum, satıcıyla sohbet başlat, ilanı şikayet et (SS önerili) veya satıcıyı engelle.

## İlgili Referanslar
- `Modules/Mezat/base.md`
- `Modules/Mezat/authz.md`
- `Rules/ModerationAndUgcRules.md`
