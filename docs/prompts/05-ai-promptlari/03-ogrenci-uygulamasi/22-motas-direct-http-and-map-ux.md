# Prompt 22 — MOTAŞ Doğrudan HTTP Hızlandırması, 15 sn Arka Plan Tazeleme, Net Harita ve ETA Sıralaması

- **Sıra:** 22
- **Bağımlılık:** `15-motas-live-transport-and-gps.md`, `21-meydan-dark-mode-and-performance.md`
- **Hedef Dosyalar:** `lib/features/modules/motas_live_gps_panel.dart`, `lib/core/transport_preload_service.dart`, `lib/features/modules/transport_screen.dart`

---

## Teorik Mimari: Neden 1 Dakika Gecikme ve Uzun Bekleme Oluşuyordu, Nasıl Çözüldü?

### 1. Darboğazların Teknik Nedeni
1. **Android Chromium Arka Plan Kısıtlaması (WebView Throttling):** `StudentShell` içinde `Opacity(0)` + `1×1` boyutunda çalışan gizli `WebViewWidget`, Android WebView tarafından arka plan/görünmez pencere olarak sınıflandırıldığı için sayfa içi JS `setInterval` zamanlayıcıları ~60 saniyede bir çalışacak şekilde yavaşlatılıyordu. Bu nedenle kullanıcı uygulamada gezinirken bile veri ~1 dakika geriden geliyordu.
2. **Ön-Yüklenen Verinin Ezilmesi (`preserveLive: false`):** `TransportScreen.initState()` açılışta `TransportPreloadService` belleğindeki veriyi alsa da hemen ardından çalışan `_bootstrapMotas()` içindeki `_selectRoute(_selectedRoute)` varsayılan olarak `preserveLive: false` çalıştığı için `_liveArrivals` listesini silip tekrar yükleme ekranı açıyordu.
3. **Her Yenilemede WebView Yeniden Başlatma:** `MotasLiveGpsCard` üzerinde `ValueKey(_liveReload)` kullanıldığı için her durak değişiminde veya yenilemede Chromium `WebViewWidget` tamamen yok edilip sıfırdan HTML/JS/CSS indiriliyordu (3–10 sn bekleme).
4. **Tek Yönlü Ön-Yükleme Uyuşmazlığı:** `TransportPreloadService` yalnızca gidiş (`stops`) duraklarını tararken `TransportScreen` gidiş + dönüş (`returnStops`) duraklarını taradığı için dönüş tarafındaki durakta `stopId` uyuşmuyor ve önbellek kullanılmıyordu.

### 2. Çözüm Mimarisi (Hibrit WebView Keşfi + Doğrudan Dart HTTP)
- **Tek Seferlik Uç Nokta Keşfi (`MotasDirectApi`):** Gizli `WebViewWidget` yalnızca ilk açılışta MOTAŞ sayfasının `window.fetch` çağrısını `_motasFetchHookJs` (`new URL(rawUrl, window.location.href).href`) ile yakalar ve tam `arrivals?` uç noktasını `MotasDirectApi.captureUrl` içine kaydeder.
- **Doğrudan HTTP Çekimi (~300 ms):** Uç nokta öğrenildikten sonra hem 15 saniyelik `TransportPreloadService` arka plan zamanlayıcısı hem de durak değişimi / **Yenile** aksiyonları `MotasDirectApi.fetchArrivals(stopId)` ile doğrudan Dart HTTP (`fetchHttpText`, `3 sn` zaman aşımı) kullanır. Böylece Chromium JS yavaşlatması ve HTML/JS yeniden indirme maliyeti tamamen ortadan kalkar.
- **Sabit WebView Anahtarı & 3 sn Spinner Tavanı:** `MotasLiveGpsCard` sabit `ValueKey('transport-live-gps')` ile yeniden kullanılır (`reloadToken`); `_armLiveRefresh()` zaman aşımı `10 sn` → **`3 sn`** seviyesine çekilir.

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **Ulaşım Saatleri** modülündeki ~1 dakikalık canlı veri gecikmesini, uzun dönen yenileme simgesini, harita netliği eksikliğini ve hat sıralama düzenini optimize et.

### 1. Doğrudan HTTP Hızlandırması ve 15 sn Ön Isıtma (`motas_live_gps_panel.dart`, `transport_preload_service.dart`)
- `_motasFetchHookJs` içinde yakalanan `fetch` URL’lerini `new URL(rawUrl, window.location.href).href` ile mutlak adrese çevir.
- `MotasDirectApi` sınıfını ekle: `captureUrl(url)` ile `arrivals?` şablonunu saklasın; `fetchArrivals(stopId)` ile hedef durağın canlı varışlarını `fetchHttpText` + `3 sn` timeout kullanarak WebView beklemeden ~300 ms içinde çeksin.
- `TransportPreloadService` içine `findNearestAcrossDirections(loc, schedule)` ekleyerek hem gidiş hem dönüş durakları arasında en yakın durağı ve yönü (`nearestIsReturn`) seç; `saveLiveData` çağrıldığında **15 saniyelik** periyodik `pollNearestLiveNow()` zamanlayıcısını başlat.
- `MotasLiveGpsCard` bileşenini `reloadToken` ile yeniden kullanılabilir yap (`didUpdateWidget` içinde `_controller.reload()`), her yenilemede `WebViewWidget`’ı baştan oluşturma.

### 2. Sıfır Beklemeli Açılış ve 3 sn Spinner Tavanı (`transport_screen.dart`)
- `TransportScreen.initState()` ve `_bootstrapMotas()` içinde `preserveLive` bayrağını koruyarak `TransportPreloadService`’ten gelen canlı verinin ezilmesini engelle.
- `_armLiveRefresh()` zaman aşımını `10 sn` yerine **`3 sn`** yap; `_refreshCurrentView()` ve `_pickStop()` içinde `MotasDirectApi.hasArrivalsTemplate` varsa doğrudan HTTP ile anında güncelle.

### 3. Net Harita ve Dakika Bazlı Hat Sıralaması (`transport_screen.dart`)
- `_InteractiveRouteMapCard`: `TileLayer` üzerinde `retinaMode: RetinaMode.isHighDensity(context)` ve `maxZoom: 19.0`, seçili durak için sokak düzeyi `16.5` yakınlaştırma, kullanıcı konumu→durak kesikli yürüme çizgisi (`StrokePattern.dashed`) ve sol üstte **`Gidiş / Dönüş • ~X m`** rozeti ekle.
- `_SelectedStopApproachingCard`: `_approachingSortKey(...)` ile yaklaşan hatları kalan dakikaya göre (`Şimdi` → `2 dk` → `5 dk` …) yukarıdan aşağı sırala; seferi biten (`Bitti`) hatları her zaman listenin en altına yerleştir.
````
