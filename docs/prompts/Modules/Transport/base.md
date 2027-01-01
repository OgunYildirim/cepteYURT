# Modules / Transport / base.md

## Modül Amacı
MOTAŞ Malatya canlı otobüs/trambüs hat ve durak takibi, çift yön (Gidiş/Dönüş) tespiti, arka plan ön yükleme ve yüksek netlikli harita görünümü.

## PDD Temel Promptu
```text
`TransportScreen`, `MotasLiveGpsCard` ve `TransportPreloadService` modülünü şu şekilde oluştur:
1. **Anında Açılış (Ön Yükleme):** `StudentShell` açılışında gizli (`Offstage`) ön ısıtma ile en yakın durak ve canlı varış/araç verileri `TransportPreloadService` belleğinde hazır tutulur; kullanıcı Ulaşım sekmesine bastığında bekleme ekranı olmadan ilk karede canlı veri görür.
2. **Doğrudan HTTP & Poller (`MotasDirectApi`):** Canlı veriyi doğrudan HTTP (~300 ms) üzerinden çek; 15 sn arka plan poller ile güncelle, manuel yenilemede spinner süresini en fazla 3 sn ile sınırla ve geçici hatalarda mevcut canlı veriyi (`preserveLive`) koru.
3. **ETA Sıralaması & Yön Bilgisi:** Yaklaşan araçları dakikaya göre (`Şimdi → 2 dk → 5 dk`) yukarıdan aşağı sırala, `Bitti` olan hatları en alta al; kartlarda `Gidiş / Dönüş • ~X m` mesafe rozetini, gerçek plaka ve hız bilgisini göster.
4. **Net Harita:** `retinaMode: true` ve `maxZoom: 19.0` (başlangıç `16.5`) ile durağın yolun hangi tarafında olduğu net görünsün.
```

## Kapsam Dışı
- Harita üzerinde gereksiz ekstra rota çizgileri ve üst üste binen bilgi rozetleri gösterilmez; yalnızca `retinaMode` ve `maxZoom: 19.0` destekli sade harita kullanılır.
- Araç plakaları yıldızlı/maskeli (`44***07`) gösterilmez; gerçek tam plaka ve hız (`km/s`) bilgisi gizlenmez.
- Manuel yenileme animasyonu 2–3 saniyeyi aşan sonsuz bekleme döngüsüne girmez.
- Malatya MOTAŞ dışındaki şehirlerin toplu taşıma hatları kapsam dışıdır.
