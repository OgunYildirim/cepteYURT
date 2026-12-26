# Prompt 15 — Canlı MOTAŞ Ulaşım Saatleri, Çift Yönlü Duraklar ve Gizli WebView GPS Takibi

- **Sıra:** 15
- **Bağımlılık:** `04-student-shell-home-services.md`, `05-official-modules.md`
- **Hedef Dosyalar:** `lib/core/motas_live_service.dart`, `lib/core/motas_routes_data.dart`, `lib/core/motas_stops_data.dart`, `lib/features/modules/motas_live_gps_panel.dart`, `lib/features/modules/transport_screen.dart`, `test/motas_live_service_test.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak öğrenci modüllerindeki **Ulaşım Saatleri** (`transport` — eski adıyla `Ulaşım & Ring Saatleri`) ekranını **MOTAŞ Malatya** verileriyle gerçek zamanlı, kullanıcı odaklı ve tek kartlı bir arayüze dönüştür.

### 1. Canlı Sefer ve Çift Yönlü Durak Ayrıştırma (`motas_live_service.dart`)
- `https://motas.com.tr/ulasim/hatlar` üzerinden tüm aktif hatları (`250+` hat) çeken `fetchAllRoutes()` ve `motas.com.tr/ulasim/hatlar/<slug>` Next.js SSR HTML’inden hafta içi / hafta sonu sefer saatlerini + **`departureStops` (Gidiş)** ve **`arrivalStops` (Dönüş)** durak listelerini ayrı ayrı ayrıştıran `MotasRouteParser` sınıfını yaz.
- Yedek referans verisi olarak `motas_routes_data.dart` ve `motas_stops_data.dart` dosyalarını ekle (`80 Trambüs`, `17A`, `17B`, `17C`, `251`, `Kampüs İçi Ücretsiz Ring` dahil).

### 2. Görünmez WebView ile Canlı Araç & Varış Verisi (`motas_live_gps_panel.dart`)
- MOTAŞ’ın `/api/motas/.../live` ve `/api/motas/.../arrivals` uç noktaları harici HTTP istemcilerine 403 döndürdüğü için Android/iOS’ta (`supportsInlineMotasWebView`) yalnızca **`1×1` boyutlu, `Opacity(0)` + `IgnorePointer`** içinde çalışan `MotasLiveGpsCard` oluştur; görünür ikinci bir kart çizme.
- `motas.com.tr/ulasim/otobusum-nerede?stop=<stopId>` sayfası yüklenirken `window.fetch` kancası (`_motasFetchHookJs`) enjekte ederek `live?variant_id=` ve `arrivals?` JSON yanıtlarını `MotasApiChannel` JavaScript kanalı üzerinden Flutter’a (`onLiveData(arrivals, vehiclesByVariant)`) aktar.
- `MotasVehicle.fromJson` içinde MOTAŞ `/live` yanıtında yer değiştirmiş gelen enlem/boylam alanlarını düzelt (`latitude: json['longitude']`, `longitude: json['latitude']`).

### 3. Tek Kartlı Kullanıcı Odaklı Arayüz (`transport_screen.dart`)
- Başlık: `_TransportWaveHeader` (`Ulaşım & Duraklar` + sağda yalnızca `H. İçi / H. Sonu` seçici — sağ üstte ayrı toolbar yenileme ikonu koyma) + hat/durak arama kutusu.
- **Yön Seçici:** Seçili hattın dönüş durakları varsa `Gidiş (N)` / `Dönüş (M)` geçişini ve harita üzerinde yön oklarını göster.
- **İnteraktif Harita (`FlutterMap`) & En Yakın Durak:**
  - Tüm durakları pin olarak göster; dokunulan durağı seç (`_pickStop`).
  - **`En Yakın`** butonuyla cihaz GPS konumuna göre en yakın durağı otomatik seç (`_resolveUserLocation(..., focusNearest: true)`).
- **Tek Ana Kart — `BU DURAĞA YAKLAŞAN HATLAR` (`_SelectedStopApproachingCard`):**
  - Sağ üstte kart yenileme ikonu (`onRefresh`), kalıcı favorileme (`★ SharedPreferences`) ve Google Maps yol tarifi ikonu bulundur.
  - Aynı durakta yenileme yapıldığında (`preserveLive: true`) mevcut canlı dakika verisini sıfırlayıp tarife tahminine zıplatma; yalnızca üstteki yenileme göstergesini döndür (10 saniye zaman aşımı koruması ile).
  - Yeni bir durak seçildiğinde veya **`En Yakın`** butonuna basıldığında canlı veri gelene kadar 2 sn tarife dakikası gösterme; bunun yerine **`Canlı veriler alınıyor...`** yükleme satırını göster.
  - `0 dk` yerine **`Şimdi`** yaz.
  - Plaka alanı `PLAN` (case-insensitive) gelen ve henüz atanmış canlı GPS aracı olmayan (`matchingVehicles.isEmpty`) seferlerde yeşil `Canlı` etiketi ve ham `PLAN` metni yerine **kehribar (`AppColors.apricot`) renkli `Planlı Sefer`** rozeti ve etiketi göster.
  - Canlı veri varsa plaka + aktif araç sayısı + kalan dakika bilgisini birleştir; alt satırda veya açılan alt pencerede o hattın tam kalkış saat tablosunu sun.

### 4. Çevrimdışı (İnternet Yok) Koruması ve Açılışta Arka Plan Ön Yükleme (`transport_preload_service.dart`, `student_shell.dart`)
- **İnternet Yokken Tarife Göstermeme (`MotasLiveService.checkInternet`):**
  - Mobilde `motas.com.tr:443` soket bağlantısıyla internet erişimini hızlıca kontrol et (`lastNetworkReachable`).
  - İnternet bağlantısı yokken `_SelectedStopApproachingCard` içinde `Tarife` / `Planlı Sefer` listesini gizle; bunun yerine **`İnternet bağlantınızı kontrol edin`** uyarısı (`Icons.wifi_off_rounded`) ve **`Tekrar Dene`** butonu göster.
  - Çevrimdışı iken 5 saniyelik arka plan zamanlayıcısı (`_connectivityTimer`) ile bağlantıyı kontrol et; internet geldiği anda otomatik olarak `_refreshCurrentView()` çağırıp canlı veriden devam et.
- **Anlık Performans İçin Arka Plan Ön Yüklemesi (`TransportPreloadService`):**
  - Kullanıcı `Ulaşım`'a tıklamayı beklemeden `StudentShell.initState` açılışında `TransportPreloadService.instance.warmUp(...)` çalıştır: Android'de konum iznini proaktif olarak iste, GPS konumunu, internet durumunu, MOTAŞ hatlarını (`fetchAllRoutes`) ve en yakın durağı arka planda hazırla.
  - `TransportScreen.initState` açılışında ön yüklenmiş `_myLocation`, `_allRoutes`, `_isOnline` değerlerini ilk karede yükle; **`En Yakın`** butonuna basıldığında konum hazırsa beklemeden `TransportPreloadService.findNearestStop` ile anında durağa odaklan ve GPS'i arka planda sessizce tazele.
````
