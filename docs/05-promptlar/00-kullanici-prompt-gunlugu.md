# Prompt Günlüğü — Geliştiricinin Verdiği Gerçek Prompt’lar (Kronolojik)

> Bu dosya, **cepteYURT** projesi geliştirilirken geliştirici tarafından yapay zekâ asistanına verilen **tüm gerçek prompt’ların birebir (ham)** ve kronolojik kaydıdır.
>
> - **Ham / Gerçek Prompt’lar (bu dosya):** Geliştirme sırasında projenin hangi kararlarla ve hangi talimatlarla şekillendiğini belgelemek içindir.
> - **Yeniden Üretilebilir Detaylı PDD Prompt’ları (`01-`..`05-` klasörleri):** Başka bir geliştirici veya yapay zekâ asistanı aynı projeyi **%80–90 eşdeğerlikte** sıfırdan üretebilsin diye hazırlanmış yapılandırılmış teknik prompt’lardır.

---

## Kronolojik Özet Tablosu

| # | Tarih (UTC) | Konu / Aşama | İlgili PDD Dosyası / Çıktı |
| --- | --- | --- | --- |
| 1 | 2026-11-20 | Arayüz ve Sistem Tasarım PDF’inin paylaşılması | `01-analiz-ve-gereksinimler/01-project-overview.md` |
| 2 | 2026-11-20 | Veritabanı/backend şeması + Flutter ile tüm projeyi kodlama | `01-kurulum-ve-veritabani/01-project-setup.md`, `02-database-implementation.md` |
| 3 | 2026-11-20 | Kaldığı yerden geliştirmeye devam | `03-ogrenci-uygulamasi/*`, `04-memur-ve-yonetici-panelleri/*` |
| 4 | 2026-11-20 | Chrome’da çalıştırma (`flutter run -d chrome`) | Çalıştırma & test |
| 5 | 2026-11-20 | Çalışan adresin sorulması | Çalıştırma & test |
| 6 | 2026-11-24 | USB’ye bağlı telefonda çalıştırma sorusu | Cihaz kurulumu |
| 7–8 | 2026-11-24 | Uygulamayı profesyonelleştirme + ekran görüntülü vize/final `.docx` raporu | UI iyileştirme & rapor `.docx` |
| 9–13 | 2026-11-24 | Release APK derleme ve Redmi Note 15 Pro’ya USB/MTP ile aktarma | `Malatya_Yurt.apk` |
| 14 | 2026-12-10 | Uygulama adı belirleme (`cepteYURT`) | `05-iyilestirme-ve-test/12-ui-refinement-and-rebranding.md` |
| 15–16 | 2026-12-10 | GitHub depo alanları ve proje açıklaması | GitHub kurulumu |
| 17 | 2026-12-10 | İlk GitHub commit’i (`4a6848c`) | `https://github.com/OgunYildirim/cepteYURT` |
| 18 | 2026-12-16 | Gerçek yurt adları, 3 panel ayrımı ve profesyonel PDD dokümantasyonu | Tüm `docs/` yapısı |
| 19 | 2026-12-16 | PDD konumunun sorulması | `docs/00-BASLA-BURADAN.md` |
| 20 | 2026-12-16 | PDD’nin anlamlı klasörlere bölünmesi + Battalgazi yurdu eklenmesi + commit (`eff614a`) | `docs/01-`..`05-`, `seed.sql` |
| 21 | 2026-12-16 | GSB Wi-Fi ilk kayıt + e-posta/şifre/OTP + her ağdan giriş + personel kullanıcı adı/şifre | `02-kimlik-ve-roller/03-authentication-and-roles.md`, `gsb_wifi_service.dart`, `MainActivity.kt` |
| 22 | 2026-12-16 | GitHub commit (`4c004ee`: `gsb wifi kontrolü v1`) | `main` branch |
| 23 | 2026-12-16 | Ekranda `Demo` yazılı hiçbir şeyin kalmaması + tüm ham prompt’ların PDD’ye işlenmesi | Bu dosya + `12-ui-refinement-and-rebranding.md` + `lib/` UI temizliği |
| 24 | 2026-12-16 | Öğrenciler arası 3 günlük toplu forum + saat pencereli günlük yemekhane yorumları (06–16 / 16–23) + iki ayrı commit | `05-official-modules.md`, `07-swap-and-community-modules.md`, `meals_screen.dart`, `forum_screens.dart` |
| 25 | 2026-12-16 | Native GSB Wi-Fi + Malatya konum servisi denetimi, `.edu.tr` isteğe bağlı doğrulama (v2), zorunlu tel no’lu & mesajlaşmalı **Mezat** modülü (3 ayrı commit) | `MainActivity.kt`, `gsb_wifi_service.dart`, `03-authentication-and-roles.md`, `07-swap-and-community-modules.md`, `mezat_screens.dart` |
| 26 | 2026-12-16 | İnternetten canlı çalışan **Malatya Nöbetçi Eczane** kart widget’ı ve ekranı (`nöbetçieczane widgetı eklendi`) | `duty_pharmacy_service.dart`, `http_text_fetcher*.dart`, `duty_pharmacies_screen.dart` |

---

## Birebir (Ham) Prompt Kayıtları

### Prompt 1 — `2026-11-20T11:20:37Z`
> @[c:\Users\ogunyildirim\Downloads\Malatya Yurt Mobil Uygulaması - Arayüz ve Sistem Tasarım Dokümanı.pdf]

- **Etkisi:** PDF tasarım dokümanı incelenerek iki bölgeli mimari (Resmi Yurt İşlemleri / Öğrenci Meydanı), modül kapsamı ve ekran gereksinimleri çıkarıldı.

### Prompt 2 — `2026-11-20T11:21:44Z`
> Veritabanı veya backend şemasını (örn. Firebase/Supabase) tasarlamamı tasarla ve ardından fluuter ile tüm projeyi kodlamaya başla.

- **Etkisi:** Supabase (PostgreSQL) seçildi; `supabase/migrations/0001_schema.sql`, `0002_logic.sql`, `0003_rls_storage.sql`, `seed.sql` ve `malatya_yurt/` Flutter iskeleti oluşturuldu.

### Prompt 3 — `2026-11-20T11:40:02Z`
> kaldığı yerden geliştirmeye devam et...

- **Etkisi:** Kalan modül ekranları (`laundry`, `meals`, `tickets`, `swap`, `posts`, `chat`, `places`, `leave`, `staff` vb.) tamamlandı.

### Prompt 4 — `2026-11-20T11:55:52Z`
> çalıştır bi cd malatya_yurt
> flutter run -d chrome

- **Etkisi:** Uygulama web/Chrome üzerinde başlatıldı.

### Prompt 5 — `2026-11-20T11:59:17Z`
> NERDE ÇALIŞIYOR ?

- **Etkisi:** Yerel geliştirme sunucusu adresi ve port bilgisi paylaşıldı.

### Prompt 6 — `2026-11-24T11:41:08Z`
> bilgisayar atelfonu bağladım bu flutter projesini nasıl telde çalıştırırım.

- **Etkisi:** USB hata ayıklama ve telefonda çalıştırma adımları aktarıldı.

### Prompt 7 — `2026-11-24T11:45:57Z`
> neyse sen uygulamayı süz tekrardan onu sonra yaparız uygulamayı biraz daha geliştir ama

- **Etkisi:** Yarım kalan talep; Prompt 8 ile tam kapsamı verildi.

### Prompt 8 — `2026-11-24T11:48:17Z`
> neyse sen uygulamayı süz tekrardan onu sonra yaparız uygulamayı biraz daha geliştir ama işlevinin dışına çıkma daha profsoynel hale getir ve bunları yaptıktan sonra ne bir docx oluştur fakat klasik mavi teman ile değil özgün sade olsun hatta gerekirse uygulamdan screenshotlar koy o docx e şöyle yap vize de ne yapıldı diye şuanki yaptığımız aşamaları tek tek yaz görsellerle desttkele yani uygulamanın kullanış açısından farkını aslında sonraasında fİNALA KADAR eklenecekler diyip database bağlantıları login mantığı ve security olarak ilertlet önce projeyi biraz daha geliştir.aNA MANTIĞININ DIŞINA çıkamadan

- **Etkisi:** Uygulama içi kullanıcı deneyimi iyileştirildi, ekran görüntüleri alınarak özgün sade tasarımlı `Malatya_Yurt_Mobil_Platformu_Vize_ve_Final_Raporu.docx` oluşturuldu.

### Prompt 9 — `2026-11-24T12:00:32Z`
> eline sağlık bu uygulamanın  apksını telefonuma atmak istyiyorum telefonum şuan usb ile bağklı ?

- **Etkisi:** Release APK derleme süreci başlatıldı (`subst X:` Türkçe karakterli yol çözümü, `gradle.properties` ayarları).

### Prompt 10 — `2026-11-24T12:07:20Z`
> niye bitmedi

- **Etkisi:** Derleme durumu ve ilerlemesi raporlandı.

### Prompt 11 — `2026-11-24T12:27:11Z`
> bunu nasıl yapıcamUSB Üzerinden Dosya Gezgini ile (Geliştirici Ayarı Gerekmez):
> Telefonunun üst bildirim panelinden USB bağlantı modunu "Dosya Aktarımı (MTP)" olarak seç.
> Bilgisayarda Bu Bilgisayar (This PC) altında görünen telefonunun Download (İndirilenler) klasörüne masaüstündeki BİTİRME PROJESİ klasöründe yer alan Malatya_Yurt.apk dosyasını sürükleyip bırak.
> Telefonunda Dosyalarım > İndirilenler klasöründen Malatya_Yurt.apk dosyasına dokunup Yükle de.

- **Etkisi:** MTP dosya aktarım adımları sadeleştirilerek açıklandı.

### Prompt 12 — `2026-11-24T12:27:51Z`
> telefon redmı note 15 pro

- **Etkisi:** Redmi Note 15 Pro / HyperOS için USB dosya aktarımı ve yükleme izni adımları verildi.

### Prompt 13 — `2026-11-24T12:29:45Z`
> seçtim

- **Etkisi:** `Malatya_Yurt.apk` telefonun depolama alanına ve `Download` klasörüne aktarıldı.

### Prompt 14 — `2026-12-10T12:31:19Z`
> bu uygulamanın ismi ne olsun cepteYURT vs gibi bu uygulmaya güzel bir isim bulalım ?

- **Etkisi:** Uygulama markası **`cepteYURT`** olarak kararlaştırıldı.

### Prompt 15 — `2026-12-10T12:32:40Z`
> buraları ne diye doldurayım ?

- **Etkisi:** GitHub "Create a new repository" ekranı için depo adı (`cepteYURT`), görünürlük ve diğer alan önerileri verildi.

### Prompt 16 — `2026-12-10T12:36:54Z`
> proje açıklamam nedir

- **Etkisi:** GitHub açıklama satırı için kısa ve açıklayıcı Türkçe proje özeti verildi.

### Prompt 17 — `2026-12-10T12:42:14Z`
> buraya bir commit at o zaman şimdi hadi https://github.com/OgunYildirim/cepteYURT bu projeyi şuanki hali ile commitle

- **Etkisi:** İlk sürüm `4a6848c` commit’iyle `main` dalına gönderildi (`feat: initial cepteYURT Flutter app and Supabase schema`).

### Prompt 18 — `2026-12-16T11:15:18Z`
> yapılması istenen diye bir şey ekledim şimdi buraya bu  yapılması istenen adlı diye eklediğim şey githuba yüklemiceksin bunu referans alarak projede değişiklikler yapacağız şöyle bir şey bu işlemleri yaparken eski promptları da düşünerek güzelce sanki en baştan yapıyormuşcasına ilerlet güzel bir şekilde olsun ilk en baştan ve artık şu ilerlemeleri yapmamız gerek öncelikle yurt adlarını da düzetleceğiz eşref bitlis kız yurdu ilhan akıncı erkek yurdu beydağı a blok ve beydağı b blok erkek öğrenci yurdu malatya kız öğrenci yurdu gözde kız öğrenci yurdu şekliinde olacak ve artık gerçekten arayüzleri de ayırmaya başla bu verdiğim promtları da pdd anlayışı ile ilgili yerlere konumlandır hocanın istediği tarzda olsun uygulama panaellerini de birbirinden memur öğrenci falan çünkü artık yavaş yavaş canlıya geçme aşamasındayız tüm kontrolleri yapacağız bu işlemleri yaptıktan sonra veritabanı işlemlerine geçiş yapacağız.Pdd profsyonel şekilde hazırlansın yani hoca istiyor ki bizim verdiğimiz promtları görmek ve o promptlar detaylı olmalı br başkası o romtları aldığında kullandığında yüzde 80 90 bizimkine eş değer olmalı şeklinde anladın mı .

- **Etkisi:** `yapılmasıistenen` GitHub dışında bırakıldı; `cepteYURT` markası tüm platform dosyalarına uygulandı; `StudentShell`, `StaffShell` (3 sekme, yurt filtreli) ve `AdminShell` (4 sekme) ile ayrı `StaffLoginScreen` oluşturuldu; kapsamlı PDD dokümantasyonu hazırlandı.

### Prompt 19 — `2026-12-16T11:22:24Z`
> pdd nerde ?

- **Etkisi:** `malatya_yurt/docs/` klasörünün konumu ve içeriği paylaşıldı.

### Prompt 20 — `2026-12-16T11:24:27Z`
> bu pdd yi de içinde anlamlı klasörlere bölsene hangisi hangi olay için yazdığımızu ne bilelim. ve bir de Battalgazi Erkek Öğrenci Yurdu da ekle o da vardı. ve sonra bir comit atalım öğrenci yurtları isimlendirilmesi eklendi diye.

- **Etkisi:** `docs/` dizini 5 anlamlı klasöre ayrıldı (`01-analiz-ve-gereksinimler`, `02-mimari-ve-veritabani`, `03-tasarim-ve-arayuz`, `04-moduller`, `05-promptlar`); `Battalgazi Erkek Öğrenci Yurdu` 7. yurt olarak eklendi; `eff614a` commit’i (`öğrenci yurtları isimlendirilmesi eklendi`) push edildi.

### Prompt 21 — `2026-12-16T11:30:46Z`
> şimdi login kısmı şöyle olacak öğrenciler ilk defa kyıt olabilmke için gsb wifi internetine bağlı olmalıdır.bu gsb wifi ağına bağlı öğrenciler ilk kayıtta mail şifre olarak giriş sağlansın mailine tek kullanımlık kod falan gelsin gsb wifi harici bir ağdayken ilk kayıt olamıcaklar fakat gsb wifi ile kayıt olan birisi ondan sonraki girişlerinde rahatlıkla farklı ağdada olsa giriş yapabilmelidir. bu yazdığım promptları da ilgili pddd dökümantsasyonları içerisne yaz ve ardından geliştirmeyi yap zaten admin ve memurlar direkt bizim atadığımız kullanıcı adı ve şifre ile giriş yapabilmeli onlara harici bir kontrol koymamıza gerek yok anlaşıldı mı . ?

- **Etkisi:** `gsb_network_rules` tablosu (34. tablo), `resolve_staff_email` RPC’si, Android `MainActivity.kt` (`tr.gov.cepteyurt/wifi`) MethodChannel’ı, `lib/core/gsb_wifi_service.dart`, `LoginScreen` (`Giriş Yap` / `İlk Kayıt`), `StaffLoginScreen` (kullanıcı adı/e-posta + şifre) ve `AdminShell` davet kullanıcı adı alanı geliştirildi; `meProvider` çıkış geçiş hatası düzeltildi; PDD dosyaları güncellendi.

### Prompt 22 — `2026-12-16T11:37:37Z`
> githuba commit edelim gsb wifi kontrolü v1 diye

- **Etkisi:** `4c004ee` commit’i (`gsb wifi kontrolü v1`) `origin/main` dalına gönderildi.

### Prompt 23 — `2026-12-16T11:39:50Z`
> ekranda demo yazılı hiçbir şey kalmasın bak bu yazdığım her şeyi pdd ye ekle yani ben bu projeyi yaparken buralara hangi promtları yazdım bunlar bilinmeli anladın mı .

- **Etkisi:**
  - Tüm gerçek geliştirici prompt’ları birebir bu dosyaya (`00-kullanici-prompt-gunlugu.md`) kaydedildi.
  - Arayüzde görünür olan tüm `DEMO:` üst şeridi, `Canlı Önizleme / Demo Modu` kartı, `GSB Wi-Fi Bağlantı Simülasyonu (Demo)` anahtarı ve `Demo modu` / `Demo doğrulama kodu` / `Demo öğrenci hesabı` / `Demo kullanıcı adları` metinleri ekranlardan tamamen kaldırıldı.
  - `lib/core/gsb_wifi_service.dart` yalnızca gerçek ağ kontrolü yapacak şekilde sadeleştirildi; widget testleri `ProviderScope` override ile doğrulandı.

### Prompt 24 — `2026-12-16T11:44:03Z`
> Birde yine sadece öğrencilerin görebileceği öğrencilerin kendileri arasında konuşabileceği bir form widgetı buraa öğrenciler bir form açabilir diğer kullanıcılar o forma öneri tavsiye yorum yazabilir veya bir kullanıcı yazılmış diğer formlara cevap yazabilir ve formlar maxsimum 3 gün kalabilir şekilde ayarlanmalı kullanıcı isterse silebilir ve bir de yemek menüsü vardı ya oranın en altına bir de forum gibi ama yorum yazma olsun o yorumlarda sabah 6-4 arası sabah kahvaltısı için akşam 4-11 için akşam yemeği için bu saatler arasında olmalı diğer saatlerde yorumlar gözükmemeli yani amaç öğrencilerin o saatler arasındaki günlük olarak kahvaltı veya akşam yemeğine verdikleri yorumlardır yemek saati bittiğinde otomatik olarak yoruma kapalı olmalı ertesi gün yorum yapılabilir hale gelecektir. bunuda yine pdd dökümanında ilgili yere ekle ve ardından commit olarak yemekhane yorum eklendi ve bir diğer commit olarak toplu form eklendi şeklinde yap.

- **Etkisi:**
  - Commit `yemekhane yorum eklendi`: `meal_comments` tablosu, `current_meal_comment_kind()` SQL fonksiyonu, saat pencereli RLS (`06:00–16:00` kahvaltı, `16:00–23:00` akşam, diğer saatlerde kapalı/gizli), `MealsScreen` altındaki günlük yemekhane yorumları bileşeni ve testleri.
  - Commit `toplu form eklendi`: `forum_topics` & `forum_comments` tabloları (maks. 3 gün ömürlü, yalnızca aktif öğrencilere açık RLS), yanıt/yorum ve silme destekli Öğrenci Toplu Forumu ekranları (`forum_screens.dart`) ve testleri.

### Prompt 25 — `2026-12-16T11:56:11Z`
> gsb wifi kontrolü natşve servisleri bi kontrol et hani kullanıcıdan konum falan isticek ya konumu da şu şekil eğer gerekiyorsa biz yurtta öğrencilerin birbirnnie satabileceği yer yaptık mı Mezat diye bir card widget da yapalım eğer böyle bir şey yapmadıysak kullanıcılar kullanmadıkları eşyaları satıp kiralıyabilmeli kullanıcı ordaki ürünleri görebilmeli ve mesajlaşma yolu ile iletişme geçebilmeli ilanı açarken telno yazma gibi bi zorunluluğu olmalı ve şöyle bir şey kullanıcılar girerken edu.tr mailine gerek yok eğer öğrenci isterse edu.tr ile kendini doğrulayabilmeli giriş şartı için gsb wifi ve konum malatya olması bizim için yeterlidir . bu güncellemeleri adım adım yap hepsinini commitini ilgili güncellemeden sonra yap gsb wifi kontrolü v2 yap gsb wifi native servis eklendi yap Öğrenciler için mezat widget eklendi yap.  ve yine bu yazdığım promtları ayrı ayrı pdd dökümanlarına ekle.

- **Etkisi:**
  - Commit `gsb wifi native servis eklendi`: `MainActivity.kt` (sistem konum servisi kontrolü, `getCurrentLocation` + `lastKnownLocation` koordinat okuma, `openLocationSettings` / `openAppSettings`) ve `GsbWifiService.isInMalatya(...)` Malatya sınır kutusu kontrolü.
  - Commit `gsb wifi kontrolü v2`: Öğrenci ilk kaydında `.edu.tr` zorunluluğunun kaldırılması (GSB Wi-Fi + Malatya konumu yeterli), profilde isteğe bağlı `.edu.tr` doğrulama rozeti (`edu_email`, `is_edu_verified`).
  - Commit `Öğrenciler için mezat widget eklendi`: `mezat_items` & `mezat_contacts` (telefon gizli, RLS korumalı) tabloları, Ana Sayfa `Mezat` kart widget’ı, satılık/kiralık ilan açma (zorunlu telefon no) ve mesajlaşma ile iletişim.

### Prompt 26 — `2026-12-16T12:09:10Z`
> şimdi ek oolarak yani canlı çalışacak bir şeye ihtiyacımız var malatya da ki öğrenciler için olduğu için malatya nöbetçi eczane diye de bir cardwidgett yapıp intrenetten bu bilgileri çekip kullanıcıya vereblmemi zlazım kulllanıcı ordan rahatlıkla iletişime geçip konumunu görebilmeli adını vs vs listelenmeli güzelce nöbetçi eczaneler bunu da yap ama CANLI demo değil  ve bunu da nöbetçieczane widgetı eklendi diye belli et.

- **Etkisi:**
  - Commit `nöbetçieczane widgetı eklendi`: Resmi `malatyaeczaciodasi.org.tr/nobetci-eczaneler` (ve canlı yedek `malatya.eczaneleri.org`) üzerinden sahte veri olmadan canlı çekim (`DutyPharmacyService`, `dart:io` `HttpClient`), Ana Sayfa `DutyPharmacyCardWidget`, arama/ilçe filtresi/ara/konum/kopyala/paylaş aksiyonlu `DutyPharmaciesScreen` ve HTML ayrıştırıcı testleri.
