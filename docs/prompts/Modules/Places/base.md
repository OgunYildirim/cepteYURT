# Modules / Places / base.md

## Modül Amacı
Malatya'da öğrencilerin gidebileceği ders çalışma, uygun fiyatlı yemek ve kafe mekanları (`PlacesScreen`); arama, etiket filtresi, puanlama, sponsorlu reklamlar ve isimsiz öneri şikayeti.

## PDD Temel Promptu
```text
`PlacesScreen` modülünü şu şekilde oluştur:
1. **Arama & Filtreleme:** Üstte `280 ms` debounce'lu arama çubuğu (`Mekan, semt veya özellik ara…`) ve altında kategori çipleri (`Tümü`, `Sessiz Ders Çalışma`, `Uygun Fiyatlı Yemek`, `Gece Açık`, `Sosyal / Kafe`).
2. **Mekan Kartı:** Öneren öğrencinin adı/soyadı kartta kesinlikle gösterilmez. Sponsorlu mekanlar en üstte `Reklam` rozeti ve kampanya kutusuyla vurgulanır; 1–5 yıldız puanlama ve `Harita` linki bulunur.
3. **Mekan Öner (`_PlaceForm`):** `TrustScoreWarningBanner` ve `CompactActionFab` (`Mekan Öner`) kullanılır.
```

## Kapsam Dışı
- Mekan öneri kartlarında öneren öğrencinin ad/soyad bilgisi açıkça listelenmez.
- Mekanlar üzerinden online masa rezervasyonu, kupon satışı veya ödeme alma işlemi yapılmaz.
- Admin hesabı üzerinden paylaşılan mekan/reklam kartları engellenemez; ancak uygunsuz öğrenci önerileri şikayet edilebilir.
