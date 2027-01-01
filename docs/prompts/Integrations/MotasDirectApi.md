# PDD Entegrasyon Promptu — `MotasDirectApi.md` (MOTAŞ Doğrudan HTTP, Ön-Yükleme ve ETA)

## Amaç
Malatya MOTAŞ canlı ulaşım verilerini WebView gecikmesi olmadan doğrudan HTTP üzerinden çekmek, arka planda ön-yüklemek ve kullanıcıya en fazla 2–3 saniyelik yenileme süresiyle en güncel varış sırasını sunmak.

## PDD Promptu
```text
Ulaşım entegrasyonunu (`MotasDirectApi` + `TransportPreloadService`) şu mimariyle geliştir:

1. **Doğrudan HTTP İstemcisi ve Ön-Yükleme:**
   - Uygulama açılışında ve kullanıcı uygulama içinde gezinirken `TransportPreloadService` GPS konumuna göre en yakın durağı ve varsayılan gidiş/dönüş bilgisini önceden çeker.
   - Kullanıcı Ulaşım sekmesine girdiğinde en yakın durak ve canlı araçlar bekleme ekranı göstermeden hazır gelir; yalnızca farklı bir durak seçildiğinde taze istek atılır.

2. **Canlı Yenileme ve Zaman Aşımı Sınırı:**
   - Otomatik arka plan yenilemesi `15 saniye` aralıklarla çalışır.
   - Manuel yenileme (refresh) butonu en fazla `2–3 saniye` döner; yanıt gecikse bile sonsuz dönen spinner durumuna düşmez.

3. **Veri Gösterimi ve Sıralama Kuralları:**
   - Araç plakaları maskelenmez (`44***07` gibi yıldızlı değil, gerçek tam plaka) ve anlık hız (`km/s`) bilgisi gösterilir.
   - Sıralama: Yaklaşan araçlar yukarıdan aşağıya en kısa varış süresine göre (`Şimdi` → `2 dk` → `5 dk` …) sıralanır; seferini tamamlamış (`Bitti`) araçlar her zaman listenin en altına yerleştirilir.
```

## İlgili Referanslar
- `Modules/Transport/base.md`
- `Screens/TransportScreen.md`
- `Rules/PerformanceAndConcurrencyRules.md`
