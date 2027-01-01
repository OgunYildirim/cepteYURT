# PDD Ekran Promptu — `TransportScreen` (MOTAŞ Canlı Ulaşım ve Harita)

## Amaç
Malatya'daki öğrencilerin en yakın durağı, gidiş/dönüş yönünü ve yaklaşan otobüs/trambüs araçlarını sıfıra yakın bekleme süresiyle canlı takip etmesini sağlamak.

## Ekran Bileşenleri
- **Üst Kontrol Alanı:**
  - En yakın durak bilgisi (kullanıcı uygulamada gezinirken arka planda ön-yüklenmiş veriden anında dolar).
  - Gidiş / Dönüş yön seçici ve manuel durak seçme penceresi.
  - Yenile butonu (maksimum 2–3 saniyelik kısa animasyon; sonsuz dönme engellenir).
- **Yüksek Netlikli Sade Harita:**
  - `retinaMode` ve `maxZoom: 19.0` ile durağın yolun hangi tarafında (gidiş mi dönüş mü) olduğu sokak düzeyinde net görünür.
  - Gereksiz ekstra çizgi ve üst üste binen rozetler olmadan sade harita düzeni korunur.
- **Canlı Araç Kartları:**
  - Sıralama: En yakın varıştan uzağa (`Şimdi` → `2 dk` → `5 dk` …); seferini tamamlamış araçlar (`Bitti`) her zaman listenin en altına atılır.
  - Maskesiz tam plaka (`44 XX 007` gibi gerçek plaka, `***` yok) ve anlık hız (`km/s`) bilgisi görünür.

## Performans Kuralı
- En yakın durak ve ilk yön verisi uygulama açıkken önceden önbelleğe alınır; ekrana girildiğinde bekleme olmadan gösterilir.

## İlgili Referanslar
- `Modules/Transport/base.md`
- `Modules/Transport/authz.md`
- `Rules/PerformanceAndConcurrencyRules.md`
