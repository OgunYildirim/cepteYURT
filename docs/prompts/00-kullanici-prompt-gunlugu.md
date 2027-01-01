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
| 3 | 2026-11-20 | Kaldığı yerden geliştirmeye devam | `03-ogrenci-uygulamasi/*`, `04-yonetici-paneli/*` |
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
| 27–28 | 2026-12-16 | Nöbetçi eczane kapsam netleştirmesi: yurda mesafe ve Google kazıma yok; **adı, mahallesi/adresi, konumu, telefon numarası** yeterli | `05-official-modules.md`, `official-services.md` |
| 29 | 2026-12-16 | Aralık 2026 yurt yemek menüsünün (1–31 Aralık, kahvaltı + akşam) manuel eklenmesi | `lib/data/monthly_menus.dart`, `supabase/december_2026_meals.sql`, `meals_screen.dart` |
| 30 | 2026-12-16 | Ana Sayfa **Otomatik GSB Wi-Fi** bağlantı widget’ı ve cihaz içi şifreli kasa (`otomatik gsb wifi widget ı`) | `14-auto-gsb-wifi-widget.md`, `GsbCredentialVault.kt`, `GsbPortalActivity.kt`, `gsb_wifi_connect_screen.dart` |
| 31 | 2026-12-16 | Canlı GSB Wi-Fi ağ/portal incelemesi ve çok sinyalli **otomatik yurt analizi** (`ProfileSetupScreen` ön seçim) | `gsb_dorm_analyzer.dart`, `MainActivity.kt`, `GsbPortalActivity.kt`, `profile_setup_screen.dart`, `auth-and-profile.md` |
| 32 | 2026-12-16 | **`Son Hareketler Listesi`** (`Yurt Adı` sütunu) üzerinden **canlı otomatik yurt adı çekimi** (Dart + Android WebView) | `gsb_portal_dorm_parser.dart`, `gsb_portal_dorm_fetcher*.dart`, `GsbPortalActivity.kt`, `gsb_dorm_analyzer.dart`, `gsb_dorm_analyzer_test.dart` |
| 33 | 2026-12-16 | Sakin kurumsal tema, sol üç çizgi menüsü (**Drawer**) ve sade 2×2 **Hızlı Araçlar** ana sayfa düzeni | `core.dart`, `modules.dart`, `student_drawer.dart`, `student_shell.dart`, `home_screen.dart`, `services_screen.dart`, `square_screen.dart`, `profile_screen.dart` |
| 34 | 2026-12-16 | Tarayıcısız sessiz GSB Wi-Fi bağlantısı, koyu mod okunurluğu, tek onay mesajı ve ilk kayıtta **Ad Soyad + GSB T.C./Şifre** | `GsbSilentConnector.kt`, `gsb_wifi_connect_screen.dart`, `login_screen.dart`, `demo_backend.dart`, `repos.dart` |
| 35 | 2026-12-16 | Kayıt sırasında GSB Wi-Fi’den çekilen **kaldığı yurt** alanının değiştirilemez (kilitli) gösterilmesi | `login_screen.dart`, `profile_setup_screen.dart`, `gsb_dorm_analyzer_test.dart`, `widget_test.dart` |
| 36 | 2026-12-16 | **`İlk Kayıt`** ekranının uygulama temasına uygun düzenli kartlarla sadeleştirilmesi (ilerleme şeridi kaldırıldı) | `login_screen.dart` |
| 38 | 2026-12-23 | Supabase uzaktan bağlantı uyumu (`handle_new_user` + `protect_profile_columns`), **NotchDock** footer ve **TR / EN** dil desteği | `0002_logic.sql`, `supabase-baglanti-rehberi.md`, `student_shell.dart`, `student_drawer.dart`, `app_i18n.dart` |
| 39 | 2026-12-23 | 3 referans video akışının **cepteYURT**’a uyarlanması: Dalgalı başlık + 6 kutulu OTP + Doğrulandı geçişi, **NotchDock**, **Görünüm & Ayarlar** ekranı | `login_screen.dart`, `appearance_screen.dart`, `core.dart`, `providers.dart`, `main.dart` |
| 40–46 | 2026-12-23 | Dalgalı login, GSB mini kutular, OTP çıkış düzeltmesi, logo & e-posta şablonları, canlı MOTAŞ SSR hat/harita, **Aura** başlık stilleri | `aura_header.dart`, `motas_live_service.dart`, `transport_screen.dart`, `email_templates/*.html` |
| 47 | 2026-12-24 | Animasyonlu login motion paketi (`auth/motion/*`), Supabase yarışma/iletişim/kurutma/UGC kuralları, admin canlı içerik & sponsorlu mekan yönetimi, Android bildirim/alarm servisi | `4f44aad`..`9291970`, `competitions*.dart`, `admin_content_tab.dart`, `NotificationReceiver.kt`, `0004_ugc_account_delete.sql` |
| 48 | 2026-12-25 | E-posta doğrulama şablonundaki logo yolunun `assets/images/logo.png?v=2` olarak düzeltilmesi | `confirm_signup.html`, `magic_link_login.html` |
| 49 | 2026-12-25 | MOTAŞ çift yönlü (`Gidiş`/`Dönüş`) canlı durak ayrıştırması (`departureStops` & `arrivalStops`) | `motas_live_service.dart`, `transport_screen.dart`, `449139b` |
| 50 | 2026-12-25 | Gizli `Opacity(0)` WebView ile `arrivals?` / `live?variant_id=` JSON yakalama ve doğrudan `BU DURAĞA YAKLAŞAN HATLAR` tek kartına bağlama (alttaki ikinci kart kaldırıldı) | `motas_live_gps_panel.dart`, `transport_screen.dart`, `40dae7b` |
| 51 | 2026-12-25 | Kayıtlı kullanıcılar için her uygulama açılışında `CepteYurtOpeningOverlay` cepteYURT animasyonu | `opening_splash_overlay.dart`, `main.dart`, `e6087c3` |
| 52 | 2026-12-25 | `0 dk` → `Şimdi`, yenilemede mevcut canlı veriyi koruma (`preserveLive`), `En Yakın` durağa basınca tarife yerine yükleniyor durumu, `PLAN` seferlerde kehribar **`Planlı Sefer`** rozeti ve toolbar sağ üst yenileme ikonunun kaldırılması | `transport_screen.dart`, `862e254`, `104b5dc` |
| 53 | 2026-12-25 | Android bildirim durum çubuğu ikonunun **cepteYURT** logolu şeffaf tek renkli vektör (`ic_stat_cepteyurt.xml`) ile düzeltilmesi ve zamanlı bildirim çift tetikleme koruması | `ic_stat_cepteyurt.xml`, `NotificationReceiver.kt`, `MainActivity.kt`, `student_shell.dart` |
| 54 | 2026-12-25 | Admin **Bildirim & Zamanlayıcı Merkezi** RLS düzeltmesi (`notif_admin_insert` + `notif_admin_read`) ve **`Gönderilen Bildirimler`** geçmiş/alıcı takip widget’ı | `0005_notifications_admin_insert.sql`, `admin_content_tab.dart`, `repos.dart`, `104b5dc` |
| 55 | 2026-12-25 | Yurt Konum kartlarında basılı tutup sıralama (`ReorderableListView`), `En yakın durak` kaldırma ve 7 Malatya KYK yurdunun gerçek araştırılmış adres/GPS koordinatları | `dorm_locations_screen.dart`, `demo_backend.dart`, `seed.sql`, `0006_real_dorms_and_editable_ratings.sql` |
| 56 | 2026-12-25 | Yemek Menüsü’nden `Talep – İstek` sekmesinin kaldırılması ve yıldız puanlamanın sonradan değiştirilebilir (`upsert` + RLS `UPDATE`) yapılması | `meals_screen.dart`, `repos.dart`, `0003_rls_storage.sql`, `0006_real_dorms_and_editable_ratings.sql` |
| 57 | 2026-12-25 | `Ulaşım & Ring Saatleri` → **`Ulaşım Saatleri`**; **`İkinci El & Eşya Devri`** modül/sekmesinin kaldırılarak **Mezat** altında birleştirilmesi | `modules.dart`, `square_screen.dart` |
| 58 | 2026-12-25 | Mezat filtre sadeleştirmesi (kategori şeridi yerine `Filtre` alt penceresi), 4 kartlı profesyonel **İlan Ver** ekranı ve sohbet ekranında üst sade butonun kaldırılıp `Şikayet Et` aksiyonunun öne çıkarılması | `mezat_screens.dart`, `chat_screens.dart`, `widget_test.dart` |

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

- **Etkisi:** Kalan modül ekranları (`laundry`, `meals`, `tickets`, `swap`, `posts`, `chat`, `places`, `leave`, `admin` vb.) tamamlandı.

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
> yapılması istenen diye bir şey ekledim şimdi buraya bu  yapılması istenen adlı diye eklediğim şey githuba yüklemiceksin bunu referans alarak projede değişiklikler yapacağız şöyle bir şey bu işlemleri yaparken eski promptları da düşünerek güzelce sanki en baştan yapıyormuşcasına ilerlet güzel bir şekilde olsun ilk en baştan ve artık şu ilerlemeleri yapmamız gerek öncelikle yurt adlarını da düzetleceğiz eşref bitlis kız yurdu ilhan akıncı erkek yurdu beydağı a blok ve beydağı b blok erkek öğrenci yurdu malatya kız öğrenci yurdu gözde kız öğrenci yurdu şekliinde olacak ve artık gerçekten arayüzleri de ayırmaya başla bu verdiğim promtları da pdd anlayışı ile ilgili yerlere konumlandır hocanın istediği tarzda olsun uygulama panaellerini de birbirinden admin öğrenci falan çünkü artık yavaş yavaş canlıya geçme aşamasındayız tüm kontrolleri yapacağız bu işlemleri yaptıktan sonra veritabanı işlemlerine geçiş yapacağız.Pdd profsyonel şekilde hazırlansın yani hoca istiyor ki bizim verdiğimiz promtları görmek ve o promptlar detaylı olmalı br başkası o romtları aldığında kullandığında yüzde 80 90 bizimkine eş değer olmalı şeklinde anladın mı .

- **Etkisi:** `yapılmasıistenen` GitHub dışında bırakıldı; `cepteYURT` markası tüm platform dosyalarına uygulandı; `StudentShell`, `AdminShell` (3 sekme, yurt filtreli) ve `AdminShell` (4 sekme) ile ayrı `AdminLoginScreen` oluşturuldu; kapsamlı PDD dokümantasyonu hazırlandı.

### Prompt 19 — `2026-12-16T11:22:24Z`
> pdd nerde ?

- **Etkisi:** `malatya_yurt/docs/` klasörünün konumu ve içeriği paylaşıldı.

### Prompt 20 — `2026-12-16T11:24:27Z`
> bu pdd yi de içinde anlamlı klasörlere bölsene hangisi hangi olay için yazdığımızu ne bilelim. ve bir de Battalgazi Erkek Öğrenci Yurdu da ekle o da vardı. ve sonra bir comit atalım öğrenci yurtları isimlendirilmesi eklendi diye.

- **Etkisi:** `docs/` dizini 5 anlamlı klasöre ayrıldı (`01-analiz-ve-gereksinimler`, `02-mimari-ve-veritabani`, `03-tasarim-ve-arayuz`, `04-moduller`, `05-promptlar`); `Battalgazi Erkek Öğrenci Yurdu` 7. yurt olarak eklendi; `eff614a` commit’i (`öğrenci yurtları isimlendirilmesi eklendi`) push edildi.

### Prompt 21 — `2026-12-16T11:30:46Z`
> şimdi login kısmı şöyle olacak öğrenciler ilk defa kyıt olabilmke için gsb wifi internetine bağlı olmalıdır.bu gsb wifi ağına bağlı öğrenciler ilk kayıtta mail şifre olarak giriş sağlansın mailine tek kullanımlık kod falan gelsin gsb wifi harici bir ağdayken ilk kayıt olamıcaklar fakat gsb wifi ile kayıt olan birisi ondan sonraki girişlerinde rahatlıkla farklı ağdada olsa giriş yapabilmelidir. bu yazdığım promptları da ilgili pddd dökümantsasyonları içerisne yaz ve ardından geliştirmeyi yap zaten admin ve adminlar direkt bizim atadığımız kullanıcı adı ve şifre ile giriş yapabilmeli onlara harici bir kontrol koymamıza gerek yok anlaşıldı mı . ?

- **Etkisi:** `gsb_network_rules` tablosu (34. tablo), `resolve_admin_email` RPC’si, Android `MainActivity.kt` (`tr.gov.cepteyurt/wifi`) MethodChannel’ı, `lib/core/gsb_wifi_service.dart`, `LoginScreen` (`Giriş Yap` / `İlk Kayıt`), `AdminLoginScreen` (kullanıcı adı/e-posta + şifre) ve `AdminShell` davet kullanıcı adı alanı geliştirildi; `meProvider` çıkış geçiş hatası düzeltildi; PDD dosyaları güncellendi.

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

### Prompt 27 — `2026-12-16T12:12:32Z`
> şey yapamaz mısın ordaki 5 eczaneyi çektikten sonra google da biz çekelim o veriyi sonrasında kullnaıcıya gerekli detayları verdirelim anladın mı mantığı ?

- **Karar:** Google arama sayfalarının doğrudan kazınması anti-bot/CAPTCHA ve kullanım şartları nedeniyle uygun değildir; ek detay gerekiyorsa resmi Google Places API anahtarı veya ücretsiz koordinat servisi tercih edilir.

### Prompt 28 — `2026-12-16T12:13:43Z`
> yurda olan mesafe falan istemiyorum ona gerek yok  mahallesi konumu adı telefon numarası olsa yeterli .

- **Etkisi:** Kapsam netleştirildi — nöbetçi eczane modülünde **yurda mesafe hesabı ve Google API/scraping kullanılmayacak**; canlı `malatyaeczaciodasi.org.tr` kaynağından gelen **adı, mahallesi/ilçesi & açık adresi, konumu (Google Maps linki) ve telefon numarası** yeterlidir.

### Prompt 29 — `2026-12-16T19:07:47Z`
> yurt yemek menüsü için her ay kendim manuel eklemeliyim sen de şimdi bunları ekle bu bu aralık ayının menüleri hadi yap bakalım [1.12.2026 – 31.12.2026 haftalık tablo metni]

- **Etkisi:**
  - `lib/data/monthly_menus.dart`: 1–31 Aralık 2026 için tüm kahvaltı ve akşam menüleri (`31` gün × `2` öğün) gelecek aylarda elle kolayca eklenebilecek şekilde tanımlandı.
  - `supabase/december_2026_meals.sql`: Canlı Supabase için 7 aktif yurda idempotent yükleme dosyası (`434` satır) oluşturuldu.
  - `DemoBackend` örnek rastgele menü döngüsü yerine `allMonthlyMenus` verisine bağlandı; `MealsScreen` tüm ayın günlerini (1–31, bugüne odaklı) gösterir hale getirildi.
  - Metinde `...` olarak kesik gelen 4 akşam öğünü satırı (6, 13, 20 ve 27 Aralık) uydurulmadan olduğu gibi bırakıldı.

### Prompt 30 — `2026-12-16`
> bir de bir widget daha ekleyeceğiz otomatik GSB Wifi bağlanma eklentisi oluyor ya biz normalde gsb wifi ye bağlanmak için dakikalarca kullanıcı adı şifre doldurma ekranını bekliyoruz ama uygulamamızda tıklayınca otomatik gsb wifi bağlayan bir şey olsa ilk bağlanmada kullanıcıdan gsb wifi için tc ve şifre doldurulması gerekiyor fakat o ekranın otomatik kullanıcıya düşmesi çok uzun sürüyor bizde o widgeta tıklayınca kullanıcıyı o ilgili sayfaya götürüp ilk girişi ise eğer tc ve şifresini isteyeeceğiz ve otomatik bağlanacak burada kullanıcıya verilerinin bizler taraından görünmediğini söyle ve ek olarak sadece ilk girişte bilgileriniz istenecektir sonrasında buradan otomatik gsb wifiye bağlanaiblirsiniz şeklinde bir mesaj akan bir mesaj kullanıcıya örneğin gsb wifi ağına bağlanılıyor lütfen bekleyin gibisinden kullanıcıya bekleme aşamasında bilgilendirici şeyler olsun . bunuda pdd ye ekle ve commit oalrak otomatik gsb wifi widget ı yaz.

- **Etkisi:** Commit `60f1faa` (`otomatik gsb wifi widget ı`) ile `GsbCredentialVault.kt` (`AndroidKeyStore AES/GCM`), `GsbPortalActivity.kt` (`bindProcessToNetwork`, SSL doğrulamalı `WebView`, CAPTCHA kontrollü otomatik doldurma), `GsbWifiConnectCard`, `GsbWifiConnectScreen` (3 sn akan bilgilendirme mesajı, açık gizlilik notu, ilk giriş / hızlı yeniden bağlanma) ve `test/gsb_wifi_connect_test.dart` eklendi.

### Prompt 31 — `2026-12-16`
> şöyle bir şey fark ettim gsb wifi ile kayıt olan kişinin kaldığı yurdun adını bulabiliyoruz yani kişiye kaldığı yurdu vs seçtirmek yerine otomatik olarak gsb wifi ile kayıt olurken onları çekebiliyor olmamız lazım canlı olarak dene ve test et canlı gerçek çalışsın bunuda pdd ye ekle ve sonrasında gsb wifiden yurt analizi yapmalısın.

- **Etkisi:**
  - Canlı `GSBWIFI` ağı ve `https://wifi.gsb.gov.tr/` portalı incelendi (kişisel veriler maskelendi); bulgular `docs/04-moduller/kimlik-ve-roller/auth-and-profile.md` ve `03-authentication-and-roles.md` dosyalarına işlendi.
  - `lib/core/gsb_dorm_analyzer.dart`: `portal` → `ssid` → `bssid` → `subnet` → `gps` → `none` öncelikli çok sinyalli yurt analiz servisi oluşturuldu (Türkçe normalizasyon, CIDR alt ağ kontrolü, Haversine mesafe analizi, Beydağı A/B Blok yakınlık uyarısı).
  - `MainActivity.kt` ve `GsbPortalActivity.kt`: `bssid`, `localIp`, `gatewayIp` ve salt okunur (kişisel veri içermeyen) `portalDormName` / `portalLocationLabel` okuma eklendi.
  - `ProfileSetupScreen`: İlk kurulumda **`GSB Wi-Fi Yurt Analizi`** kartı ve otomatik yurt ön seçimi (kullanıcı dilediğinde değiştirebilir veya yakın yurt çiplerinden onaylayabilir) eklendi.
  - `test/gsb_dorm_analyzer_test.dart` birim ve widget testleri eklendi.

### Prompt 32 — `2026-12-16`
> giriş yaptıktan sonra  son hareketler listesinde aslında yurt adı yazıyor oradan kullanıcının yurt adını otomatik çekmeliyiz .

- **Etkisi:**
  - Resmi `https://wifi.gsb.gov.tr/` ana sayfasındaki **`Son Hareketler Listesi`** (`servisUpdateForm:j_idt125` / PrimeFaces AJAX) akışı canlı olarak doğrulandı; tablonun `['Giriş Saati', 'Yurt Adı', 'İndirme(MB)', 'Yükleme(MB)', 'Süre(Sn)']` şemasından **`BEYDAĞI ÖĞRENCİ YURDU`** canlı Dart koduyla başarıyla çekildi (yalnızca `Yurt Adı` alınır; kullanıcı adı, T.C., çerez, giriş saati ve kota verileri saklanmaz).
  - `lib/core/gsb_portal_dorm_parser.dart` ve `lib/core/gsb_portal_dorm_fetcher*.dart` oluşturuldu; `GsbWifiService.check()` GSB Wi-Fi bağlantısında otomatik çağırır.
  - `GsbPortalActivity.kt`: Oturum açıldığında `Son Hareketler Listesi` butonunu bir kez otomatik tıklayıp AJAX ile gelen tablodan `Yurt Adı` bilgisini `cepteyurt_gsb_meta` içine kaydeder ve `Ana Sayfa`ya döner.
  - `GsbDormAnalyzer`: `portalLastActions` en yüksek öncelik kaynağı eklendi; tekil yurtlarda yüksek güvenle otomatik seçer, `BEYDAĞI ÖĞRENCİ YURDU` gibi çok bloklu kampüs adlarında **`Beydağı A Blok` / `Beydağı B Blok`** çiplerini gösterir (GPS varsa daha yakın bloğu önerir).

### Prompt 33 — `2026-12-16`
> bir de şu arayüzümüzü profosyonel bir tema yapalım widgetlar cardlar yukarı aşşağı panel sola bir üç çizgi koyup oraya profil vs vs card widgetların renk temalarını biraz değiştirelim fakat göz almasın şık zarif ve boğmayan renkler backgroundda aynı şekilde bu şekilde bir tasarım deneyelim her şey net ve kargaşadan uzak bir şekilde kullanıcı odaklı olsun çok fazla içerik var onun için kullancııların içeride boğulmasını istemiyorum her şeyin net olduğu şeyler gerekirse uygun küçük simgerler ile görsel olarak da kalıcılığı arttırabilirsin.

- **Etkisi:**
  - `lib/core/core.dart`: Göz yormayan açık (`#F5F7F8` porselen zemin, `#FFFFFF` ince kenarlıklı kartlar, `#E5EBEF` çizgiler) ve koyu (`#0F151A` / `#172027`) tema oluşturuldu; renkler sakin 4 tonda toplandı (teal-slate `#1F5E63`, yumuşak kayısı `#B97D38`, indigo-slate `#525B84`, arduvaz mavi `#3B6B8C`, yumuşak kiremit `#A64545`).
  - `lib/features/shell/student_drawer.dart`: Sol üst üç çizgi (**Drawer**) menüsüne profil özeti, ana bölümler, bildirimler, sohbetler, yemek menüsü, Otomatik GSB Wi-Fi, Nöbetçi Eczane, izin sayacı, koyu/açık tema anahtarı ve güvenli çıkış yerleştirildi.
  - `HomeScreen`: Ferah üst çubuk, **`Bugün Yurtta`** (çamaşırhane, ring, günün menüsü), **2×2 `Hızlı Araçlar` ızgarası** (`Toplu Forum`, `Mezat`, `Nöbetçi Eczane`, `GSB Wi-Fi`), sabitlenen kısayollar ve son duyurular ile dikey kalabalık azaltıldı.
  - `ServicesScreen`, `SquareScreen`, `ProfileScreen` ve kart widget’ları (`MezatCardWidget`, `DutyPharmacyCardWidget`, `GsbWifiConnectCard`) aynı sakin yüzey dili ve tema uyumlu metin renklerine geçirildi; `test/student_drawer_theme_test.dart` eklendi.

### Prompt 34 — `2026-12-16`
> gsb ye bağlanma widgetında kullanıcıyı tarayıcıya vs göndertme orası kötü olmuş kullanıcı görmesin sadece kullanıcıya sadece yukarıdaki canlı akış measjı ile bilgilendrime verilecek ve eğer bağlıysa o akış tek mesaj haline dönüp bağlantı sağlandı tarzı orada yazacak ve bir de gece modunda yazılar okunaklı olmalış karanlık kalıyor onuda düzelt ek olarak kayıt olunca  ve bir de kullanıcı ilk logginde hani gsb wifi ile bağlanıyor ya orada gsb wifi ile bağlandığında kullanıcının hatta şöyle yapmalıyız demek ki anladm kullanıcıya ilk kayıtta da o zaman gsb tc ve şifresini isticez oradan hem bağlantı sağlayacağız hemde otomatik yurt adını çekeceğiz ve kullanıcıya ek oalrak isim soy isim bilgisi girmesini de isteyip login yapacağız bu mantık daha iyi gibi bu promptu da pdd ye ekle ve ardından commit olarak gsb wifi login geliştirmesi diye commit at .

- **Etkisi:**
  - `GsbSilentConnector.kt`: Kullanıcıyı tarayıcıya veya ham portal sayfasına yönlendirmeden SSL doğrulamalı ve CAPTCHA kontrollü uygulama içi sessiz GSB Wi-Fi bağlantısı + `Son Hareketler Listesi`nden otomatik `Yurt Adı` okuma eklendi.
  - `GsbWifiConnectScreen`: Tarayıcı yönlendirme (`wifi.gsb.gov.tr Aç`) kaldırıldı; bağlantı kurulduğunda üst canlı akış şeridi **`GSB Wi-Fi bağlantısı sağlandı`** tek onay mesajına dönüşür ve **`Algılanan yurt: ...`** rozetini gösterir. Açık/koyu tema okunurluğu tüm metinlerde düzeltildi.
  - `LoginScreen` (`İlk Kayıt`): **`Ad Soyad`**, **`E-posta`**, **`Şifre`**, **`T.C. Kimlik Numarası (GSB Wi-Fi)`** ve **`GSB Wi-Fi Şifresi`** alanları eklendi. T.C. ve GSB şifresi yalnızca cihazda `AndroidKeyStore AES/GCM` kasasında saklanır, hiçbir dış sunucuya gönderilmez.

### Prompt 35 — `2026-12-16`
> kullanıcı kayıt olurkne gsb bilgilerinden kaldığı yurdu da otomatik olarak çekiğ orada kaldığı yurt kısmına değiştirilemez şekilde bas.

- **Etkisi:**
  - `LoginScreen` (`İlk Kayıt`): **`Kaldığı Yurt (GSB’den otomatik)`** alanı salt okunur / kilitli (`Icons.lock_outline_rounded`) olarak eklendi; GSB Wi-Fi’den çekilen yurt adı değiştirilemez şekilde gösterilir.
  - `ProfileSetupScreen`: Portal/Son Hareketler’den doğrulanan tekil yurt adı **`Kaldığın yurt (değiştirilemez)`** alanında kilitlenir; `BEYDAĞI ÖĞRENCİ YURDU` gibi çok bloklu kayıtlarda seçim yalnızca o kampüsün bloklarıyla sınırlandırılır. Düzenleme ekranında (`edit: true`) GSB ile doğrulanmış yurt kilitli kalır.

### Prompt 36–37 — `2026-12-16`
> ilk kayıt alanının arayüzünü biraz daha profsoyonelleştir orası güzel net bir yer olsun kullanıcı bakınca her şeyi net anlayabilsin kullanıcı odaklı güzel bir tasarım uygulama temasından sapma ama .
>
> ilerleme şeridinden kasıt nedir 3 adımlı ilerleme şeridi kullanıcıyı boğabilir tek ekranda anlaışılır olması daha mantıklı değil mi

- **Etkisi:**
  - `LoginScreen` (`İlk Kayıt`): Ayrı ilerleme şeridi ve `1. / 2. / 3.` numaraları kaldırıldı; tek ekranda sakin, sade ve temaya uygun 3 başlıklandırılmış kart (`GSB Wi-Fi ve Malatya Konumu`, `Hesap Bilgileri`, `GSB Wi-Fi & Yurt Doğrulama`) bırakıldı. OTP adımı odaklanmış tek doğrulama kartında açılır.

### Prompt 38 — `2026-12-23`
> şimdi bi gerçek olarak artık database bağlama işlemini gerçekleştirelim supabase bir remote database değil mi ve bunu nasıl bağlayacağız bu projeye veritabanı bağlama işlemini gerçekleştir artık gerçek verilerle bir takım işler yapalım gerçekten login işlemleri gerçekçi olsun ve bir de tüm database tabloları vs güzel bir şekilde tasarım mimarisine uygun olacak şekilde hallet ardından pdd dökümantasyonuna da yaz ve sonrasında şu şekilde bir geliştirme yapmanı istiyorum arayüzü artık profosyonelleştirme aşamasına geçme kısmındayız 3 adet tasarım olarak bizim uygulamaya uygun şekilde olamsını istediğim şey bu aynı havalı şekilde fakat bizim tasarıma uygun olacak şekilde kısımları o şıklıkta ve canlılıkta yap footer kısmı notchdock olsun dil kısmında ingilizce türkçe olması yeterli geri kalanını aynı mantıkta fakat bizim uygulama özelinde güzelleştir ve tüm ayarlamaları yap

- **Etkisi:**
  - `supabase/migrations/0002_logic.sql`: `resolve_dorm_from_portal_name` eklendi; `handle_new_user()` `full_name` ve GSB’den gelen `detected_dorm_name` bilgisini doğrudan `profiles` tablosuna işler; `protect_profile_columns()` GSB ile kilitlenmiş `dormitory_id` alanını sunucu tarafında korur.
  - `supabase/supabase.env.example.json`, `.gitignore` (`supabase.env.json`) ve `docs/02-mimari-ve-veritabani/supabase-baglanti-rehberi.md` eklendi.
  - `StudentShell`: Ortada hızlı işlemler düğmeli **`NotchDock` (`BottomAppBar` + `CircularNotchedRectangle` + `FloatingActionButton`)** alt çubuğuna geçirildi.
  - `lib/core/app_i18n.dart`, `localeProvider`, `StudentDrawer` ve `LoginScreen`: Türkçe / İngilizce (**TR / EN**) dil seçimi eklendi.

### Prompt 39 — `2026-12-23`
> [3 referans tasarım videosu: 1) NotchDock alt bar, 2) Dalgalı login başlığı + 6 kutulu OTP + Doğrulandı geçişi, 3) Görünüm & Ayarlar (Tema Rengi, Yazı Boyutu, UI Stili, Karanlık Mod)] + 6 haneli sayısal OTP ve canlı Supabase bağlantısı.

- **Etkisi:**
  - `LoginScreen`: Dalgalı (`_WaveHeaderClipper`) üst başlık, **`AnimatedSwitcher`** ile form → **6 kutulu sayısal OTP** (`_SixBoxOtpCard`, hata durumu desteği) → **`Doğrulandı!`** kutlama kartı (`_VerifiedCelebrationCard`) geçişleri eklendi.
  - `AppearanceScreen` (`lib/features/profile/appearance_screen.dart`): Karanlık mod, 5 sakin tema rengi seçici (`appThemeSwatches`), 4 yazı boyutu (`Aa`), 3 arayüz köşe stili (`Yuvarlak`, `Yumuşak`, `Keskin`) ve **TR / EN** dil seçimi eklendi.
  - `core.dart`, `providers.dart`, `main.dart`: `appearanceProvider` üzerinden tema rengi, metin ölçeği ve kart köşe yarıçapı uygulama genelinde canlı uygulanır.
  - OTP alanları kesin 6 hane (`maxLength: 6`) ve yalnızca sayısal klavye (`FilteringTextInputFormatter.digitsOnly`) ile sınırlandı.

### Prompt 40 — `2026-12-23`
> ilk kayıt ve giriş yap ısımlarındaki alt taraftaki yerler aşırı sade bunları çok abartmadan tema ile uyumlu şekilde hafif güzeleştirelim biraz profsoyonel bir tasarım kullan sende bu temayı kullan  bu renk platlerini sevdim bu şekilde ve bir de örnek olarak sanki ben gsb wifi ile kayıt olmuşum gibi düşünerek e posta şifre yaayım yani bir test kullanıcısı ver e posta ogunyldirim@gmail.com şifre 123456 olsun ve giril yap diyince yine bir 6 haneli kodu girmem gereksin bakalım gerçekten mail gelicek mi falan ama en önemlisi giriş yap ve kayıt ekranlarının tasarımını değiştir kayıt yap ekranı da şuan hiç güzel görünmüyor orayı dadha kullanıcı odaklı yap ve bir de en yapıcna sabit metin olan şey en olmuyor onu da revize et .

- **Etkisi:**
  - `lib/features/auth/login_screen.dart`: `cepteYURT` sakin teal-slate renk paleti korunarak çift katmanlı dalgalı üst başlık (`_BackWaveClipper`, `_WaveHeaderClipper`), iç içe kutu kalabalığını kaldıran temiz alt çizgili form alanları (`_cleanUnderline`), tek satırlık kompakt GSB Wi-Fi durum şeridi (`_GsbWifiCard`) ve bölüm etiketli sade `İlk Kayıt` / `Giriş Yap` tasarımı uygulandı.
  - `LoginScreen` ve `core.dart` (`errorMessage`): Tüm sabit Türkçe etiketler, yardım metinleri, hata iletileri ve Supabase kimlik doğrulama mesajları için eksiksiz **TR / EN (`AppI18n.t`)** desteği sağlandı.
  - Canlı Supabase projesinde GSB Wi-Fi ile kayıtlı örnek öğrenci test hesabı (`ogunyldirim@gmail.com`) oluşturuldu ve doğrulandı; böylece e-posta OTP (`Şifremi unuttum / E-posta koduyla giriş`) akışı gerçek e-posta ile test edilebilir hale geldi.

### Prompt 41 — `2026-12-23`
> bu kısmı da daha güzel yapabiliriz kullanıcıının konum izni ve gsb wifi olayını daha profsooynel bir şekilde sunabiliriz burayı çok beğenmedim çünkü alt alta çok uzuyor ve karmaşık biraz daha kullanıcının gözüne hitap eden bir şey olmasını istiyorum ?

- **Etkisi:**
  - `LoginScreen` (`_GsbWifiCard` & `_StatusMiniTile`): Alt alta uzayan kırmızı kutu ve çok satırlı açıklama kaldırılarak yan yana iki kompakt durum kutusu (**`GSB Wi-Fi`** ve doğrudan tıklanabilir **`Malatya Konumu`**) + isteğe bağlı açılır bilgi simgesi (`i`) tasarımına geçildi.

### Prompt 42 — `2026-12-23`
> çıkış yap butonu çalışmıyor ve ilk girişte test olan mail ile giriş yaptım hiç kod gelmedi dierkt giriş yaptı  bir de hani tema seçme yeri var ya hespi çok güzel fakat renk uyumlarına göre tüm renklerde yazılar okunabilecek her şey okunabilecek kullanıcının göremeyeceği renk olmması gerek onları kontrol et ve dğeiştir .
>
> kod gelmedi sign link geldi birde bu ekran niye böyle altta da kod girme yeri var onu kaldır ve bir de mailden nyie kod gelmedi sign link geldi ?

- **Etkisi:**
  - `StudentDrawer` & `ProfileScreen`: Çıkış onay diyaloğu `Navigator.pop` öncesi kök `Navigator` bağlamına taşınarak **Çıkış Yap** butonunun güvenilir çalışması sağlandı.
  - `LoginScreen`, `providers.dart` (`pendingLoginOtpProvider`), `main.dart` (`AuthGate`): Canlı Supabase şifreli girişinde önce şifre doğrulanır, ardından otomatik 6 haneli e-posta OTP (`Magic Link` şablonu) gönderilip 6 kutulu kod ekranı açılır. `_SixBoxOtpCard` altındaki ikinci metin kutusu kaldırılarak doğrudan 6 kutuya odaklanıldı.
  - `core.dart` (`_contrastOn`, `buildTheme`) ve `AppearanceScreen`: 5 tema paletinin tamamında hem açık hem koyu modda `onPrimary`, `FilledButton`, `FloatingActionButton`, `SegmentedButton` ve başlık yazılarının yüksek kontrastla okunması sağlandı.

### Prompt 43 — `2026-12-23`
> bizde mailde böyle bir tasarım yapama mıyız kullanırken daha iyi olması açısından  ? ... logo konusunda promptunu değiştir ... bunu kullanalım etrafındaki beyazlıklar olmayacak zaten bunu logo diyerek kaaydet hem mailde hemde uygulamanın logosu olarak kullan ve mailide yine bizim temalara uygun şık ve havalı şekilde bir tasarım olarak yap.

- **Etkisi:**
  - `assets/images/logo.png` (`1024×1024` şeffaf köşeli PNG), Web ikonları (`web/favicon.png`, `web/icons/*`) ve Android başlatıcı ikonları (`mipmap-*/ic_launcher.png`) üretildi; `pubspec.yaml` ve `LoginScreen` üst başlığına eklendi.
  - `supabase/email_templates/magic_link_login.html` ve `supabase/email_templates/confirm_signup.html`: Logoyla uyumlu `#103F44 → #1F6E75 → #2E949B` geçişli, 6 haneli `{{ .Token }}` kutulu kurumsal e-posta şablonları oluşturuldu.

### Prompt 44 — `2026-12-23`
> battalgazi erkek yurdunu da eklicez yurtlara ve bir de bir araştıralım bu trambüs verilerini canlı olarak çekebilir miyiz bizde https://motas.com.tr/ulasim/hatlar https://motas.com.tr/ulasim/otobusum-nerede ulaşım ring saatlerini burdan canlı olarak çekebilir miyiz ?
>
> bunuda halletmeye çalışsana cnalı olarakta çekebiliriz diye düşünüyorum ... bu arayüzüde düelt o zmaan daha profsoynel öğrencilerin istediğine ulaşabildiği bir şekilde ayarla yukarıdan harita https://motas.com.tr/ulasim/otobusum-nerede burda canlı harita var haritanın üerinde durakların olduğu yerler belli bizde böyle bir şey yapalım kullanııcı tıkladığı durağa neyin ne zaman geleceğini vs görebilsin anladın mı biraz profsoyonel ve kullanışlı şey yap ekstrasını sen kendin düşün bu sayfayı bitt idenilebilecek düzeyde net ve şık yapmalıyız

- **Etkisi:**
  - `lib/core/motas_live_service.dart` (`MotasRouteParser`, `MotasLiveService`): `motas.com.tr/ulasim/hatlar/<slug>` Next.js SSR sayfalarından **Trambüs (`80`)**, **`17B`**, **`17A`**, **`17C`** ve **Battalgazi** hatlarının hafta içi / hafta sonu sefer saatlerini ve gerçek durak koordinatlarını (`departureStops`) canlı ayrıştıran servis + yedek referans saatleri eklendi (`otobusum-nerede` GPS uç noktası `/api/motas/.../live` harici isteklere `403` verdiği için canlı harita bağlantısı doğrudan entegre edildi).
  - `lib/features/modules/transport_screen.dart`: Üstte tıklanabilir durak pinli **Malatya Durak & Hat Haritası** (`_InteractiveTransitMap`), seçili durağa göre hatların **tahmini varış saati ve geri sayım paneli** (`_SelectedStopArrivalsCard`), kategori filtreleri ve yenilenmiş sefer kartları oluşturuldu.
  - `test/motas_live_service_test.dart`: MOTAŞ slug eşleştirme, SSR saat/durak ayrıştırma ve yedek sefer testleri eklendi.

### Prompt 45 — `2026-12-23`
> şöyle bir şey geldi aklıma kullanıcıya buraları yazmışsın ya aslında buraları varsayılan değilde kullanıcı örneğinn bir durağa tıklayıp bakarken orda bunu favorile desin o durağı favorilerse hemen o yukarda kısayol olarak orası olsun ve birde ben konum şeyini beğenmedim tüm duraklar olmalı bak mesela bu herhangi bir otobüsün sefer haritası trambüsünki zaten sabit diğer numarlaarın ki VE BU EN SON ATTIĞIM GÖRSELİ KADLIR KULLANICI YA ULAŞIM ARACI ARAYARAK BAKABİMLEİ ÖRNEĞİN 17B YAZIP 17B NİN O GÜNKİ KALKIŞ SAATLERİNİ GÖREBİLMELİ YA DA BİNECEĞİ DURAĞI KONUMDAN SEÇİP O DURAĞA GELEN ULAŞIM ARAÇLARINI GÖRMELİ YAKLAŞAN ARAÇLARI VE SÜERLERİ GİBİ ANLADIN MI BU ARAYÜZÜ KULLANCI ODAKLI PROFOSYONEL VE LOGİNDEKİ GİBİ DESENLİ FARKLI TARZDA BİR AURA KATACAK ŞEKİLDE BİÇİMLENDİR. GERÇEK VEİRLER OLACAĞINI UNUTMA MOBİLDE.

- **Etkisi:**
  - `MotasLiveService.fetchAllRoutes()` & `parseAllRoutesFromHtml()`: `motas.com.tr/ulasim/hatlar` üzerinden tüm aktif MOTAŞ hatları (`250+` hat) mobil cihazda canlı çekilir.
  - `TransportScreen`: Varsayılan sabit durak/filtre çipleri ve alt statik liste kaldırıldı; yerine `LoginScreen` ile uyumlu dalgalı desenli başlık + arama çubuğu (`17B`, `80`, `Battalgazi` vb.), seçili hattın **tüm gerçek duraklarını** çizen yakınlaştırılabilir harita (`InteractiveViewer`), **`Duraklar` arama penceresi**, **yaklaşan sefer süreleri**, kalıcı **`★ Favorile`** durak kısayolları (`SharedPreferences`) ve tam kalkış saat tablosu eklendi.

### Prompt 46 — `2026-12-23`
> TÜM ARAYÜZLERİ AYNI MANTIKTA AURALI FARKLI BİR TARZ KULLANABİLRSİN SOLDAN SAĞDAN ÜSTTEN ORTADAN OLACAK ŞEKİLDE BİR ARAYÜZ REVİZESİ YAP TÜM UYGULAMANIN HER YERİNE AYNI TEMA YAPIMIZI BOZMADAN LOGİNDEKİ TARZDA ŞIK VE ZARİF OLSUN HEPSNDE AYNISNI KULLANMA BİRAZ FARKLI BİR YARATICILIĞINI KONUŞTURABİLİRSİN.

- **Etkisi:**
  - `lib/core/aura_header.dart`: Her ana ekrana tema rengine (`appearanceProvider.seedColor`) göre uyarlanan 4 farklı dalga ve ışıltı geometrisi (`AuraStyle.leftSweep`, `rightSwoop`, `centerArch`, `diagonalGlow`) oluşturuldu.
  - `HomeScreen` (`leftSweep`), `ServicesScreen` (`rightSwoop`), `SquareScreen` (`centerArch`), `ProfileScreen` (`diagonalGlow` + dinamik tema renkli Dijital Öğrenci Kartı) ve `StudentDrawer` üst kartı aynı zarif aura diline geçirildi.

### Prompt 47 — `2026-12-24`
> Animasyonlu giriş/splash akışı (`auth/motion/*`), Supabase tablolarının tamamlanması (`competitions`, `contact_requests`, `laundry_dryer`, `0004_ugc_account_delete.sql`), canlı içerik/mekan/yarışma yönetimi (`AdminContentTab`), Android yerel bildirim ve zamanlanmış alarm servisi (`NotificationReceiver.kt`).

- **Etkisi:**
  - Commit `4f44aad`..`9291970`: `lib/features/auth/motion/*` animasyon bileşenleri, `competitions_screen.dart` & `competitions_store.dart`, `contact_screen.dart`, `admin_content_tab.dart` (yemek, kantin, yarışma, sponsorlu mekanlar, toplu/zamanlı bildirim), Android `NotificationReceiver.kt` (`AlarmManager`), `0004_ugc_account_delete.sql` (engelleme + 3 şikayette oto-moderasyon + hesap silme) ve `concurrency_and_ugc_test.dart` eklendi.

### Prompt 48 — `2026-12-25`
> E-posta doğrulama şablonundaki logo adresi düzenlemesi (`https://raw.githubusercontent.com/OgunYildirim/cepteYURT/main/assets/images/logo.png?v=2`).

- **Etkisi:** `confirm_signup.html` ve `magic_link_login.html` şablonlarındaki logo yolu GitHub deposunun kök dizinindeki gerçek konuma düzeltildi (`449139b`).

### Prompt 49 — `2026-12-25`
> ulaşım kısmında kacirdigimiz bir nokta var bazı duraklar karsilikli ya hani git gel olarak dusunebilirsin bunlar zaten o motasun verişinde var durak sayilarunda bir yanlışlık var biz tek yön olarak yapmışız onu canlı durak verilerine göre çek ve hangi durağa hangi araç sıralamasıni zaten çok iyi yapmistin bunu değiştirmen gerekiyor revize et bunu

- **Etkisi:** `MotasRouteParser` ve `TransportScreen`, `departureStops` yanında `arrivalStops` (dönüş duraklarını) da ayrıştırıp `Gidiş (N)` / `Dönüş (M)` seçicisiyle durak sayılarını ve durağa yaklaşan hat eşleşmelerini çift yönlü hesaplayacak şekilde güncellendi (`449139b`).

### Prompt 50 — `2026-12-25`
> WEBVİEW İÇERİSİNDEKİ GÖRÜNÜMLERİ KENDİ GÖRÜNÜMÜZÜE ÇEVİRİP WEBVİEWI KULLANICIYA GÖSTERMEDEN BİZ ORDA OKUMA YAPIP KULLANICIIYA SADE BİR ŞEKİLDE LİSTELEYELİM ... TransportScreen + MotasLiveGpsCard onLiveData entegrasyonu; alttaki Canlı Araç Takibi kartını kaldırıp tüm veriyi yukarıdaki "BU DURAĞA YAKLAŞAN HATLAR" kartına bas.

- **Etkisi:**
  - `lib/features/modules/motas_live_gps_panel.dart`: Geliştirici tarafından sağlanan `1×1` `Opacity(0)` gizli `WebViewWidget` + `_motasFetchHookJs` (`live?variant_id=` & `arrivals?` JSON yakalama) `onLiveData` callback’i ile `TransportScreen`’e bağlandı (`40dae7b`).
  - İkinci alt kart tamamen kaldırıldı; canlı dakikalar, plaka/aktif araç sayısı ve saat bilgisi doğrudan tek **`BU DURAĞA YAKLAŞAN HATLAR`** kartına aktarıldı.

### Prompt 51 — `2026-12-25`
> bir de sana demiştim ya hani uygulama illk açılınca mevcut olan kullanıcı login ekranından önce gelen bir cepteYURT animasyonu var bu sadece kullanııcı login falan olmadıysa var ben bunu kullanıcı örneğin geziniyor ana sayfada uygulamadan çıktı kapattı tekrar girdiğinde de animasyon ile girebilemesini istiyorum anladın mı şuan o yok onu eklemen gerekiyor.

- **Etkisi:** `lib/features/auth/motion/opening_splash_overlay.dart` (`CepteYurtOpeningOverlay`) oluşturuldu ve `lib/main.dart` üzerinden oturum durumundan bağımsız her uygulama açılışında gösterilecek şekilde entegre edildi (`e6087c3`).

### Prompt 52 — `2026-12-25`
> cardın sağ üstüne bir restart ikonu koysak ... 0dk kaldı yerine Şimdi yazsın ... aynı durakta Yenile'ye basıldığında mevcut canlı veriyi korusun ... en yakın durağa basınca ilk 2 sn tarife verisi gösterilmesin ... plaka PLAN yazan seferlerde Canlı yazısı yerine Planlı Sefer yazsın ... ulaşım ve duraklarda toolbardaki sağ üstteki reload ikonunu sil ona gerek yok.

- **Etkisi:**
  - Kart yenileme ikonu, `preserveLive: true` (10 sn zaman aşımı), `0 dk` → `Şimdi`, `En Yakın`/durak seçiminde `Canlı veriler alınıyor...` yükleme koruması, `_isPlannedArrival` (`plateNumber == 'PLAN'` → kehribar **`Planlı Sefer`** rozeti) ve `_TransportWaveHeader` sağ üst `Icons.sync_rounded` butonunun kaldırılması tamamlandı (`862e254`, `104b5dc`).

### Prompt 53 — `2026-12-25`
> bir de bildirim geldi bana fakat ikon gözükmüyor onu bir kontrol et neden gözükmüyor ? ... bizim ikonumuz olsun .

- **Etkisi:**
  - `R.mipmap.ic_launcher` opak gradyanlı olduğu için Android’in bildirim çubuğunda boş kareye çevirdiği tespit edildi.
  - Şeffaf arka planlı, tek renkli (`#FFFFFFFF`) **cepteYURT** telefon + yurt binası silüetli [ic_stat_cepteyurt.xml](../../android/app/src/main/res/drawable/ic_stat_cepteyurt.xml) vektör ikonu üretildi; `NotificationReceiver.buildNotification` (`#1F6E75` vurgu rengiyle) hem `NotificationReceiver.kt` hem `MainActivity.kt` için ortaklandı.
  - `student_shell.dart`: Realtime ile gelen bildirimde `_seenNotifIds.add(n.id)` eklenerek zamanlı bildirimlerin erken çift tetiklenmesi önlendi.

### Prompt 54 — `2026-12-25`
> admin panelinde bildirim ve zamanlayıcı merkezinden bildirim gönder diyince bu işlem için yetkiniz yok uyarısı alıyorum ? ... admin panelinde gönderilen bildirimleri de görebilmeliyim kullanıcı odaklı bir şekilde bldirim ve zamanlayıcı panelinin içine sonuçta admin kime ne zaman hangi mesajları göndermiş görebilmeli bunu yaptıktan sonra admin paneli bildirim widgetı diye de commiti pushla

- **Etkisi:**
  - Commit `104b5dc` (`admin paneli bildirim widgetı`): `public.notifications` tablosunda eksik olan `INSERT` ve admin `SELECT` RLS politikaları (`0005_notifications_admin_insert.sql`: `notif_admin_insert` & `notif_admin_read`) eklendi; kişisel `notifications()` sorgusu `.eq('user_id', uid)` ile sınırlandı.
  - `AdminContentTab` içinde **`_AdminBroadcastWorkspace`** + **`Gönderilen Bildirimler`** (`_AdminSentNotificationsCard`) widget’ı oluşturuldu: `batch_id`/`scope` gruplama, alıcı/yurt hedefi, okunma sayısı (`Okundu: x/N`), arama & tür filtreleri, `Alıcılar (N)` alt sayfası ve `Şablona Al` aksiyonu eklendi.

### Prompt 55–58 — `2026-12-25`
> yurt konum adresler panelinin içindeki cardları da kullancıı basılı tutup istediği sıralamayı yapabilmeli ek bilgiler kısmında en yakın duraklar kısmını kadlrıalım ona aslında daha işlevsel farklı ne yazabiliriz onu düşünelim benim onayıma sun aklına gelen fikirleri ve oradaki konum bilgileri yanlış tüm yurtların konum bilgilerini gerçekten araştır ve gerçek olanları koy, yemek menüsündeki talep istek kısmını kaldır , puanla kısmına bir kez tıklayınca bir daha değiştirilemiyor onu değiştirileibilir yap . ulaşım ve ring saatleri yerine Ulaşım Saatleri yaz , zaten mezat ile ikinci el ve eşya devri aynı şey sayılır onun için ikinci el eşya devrini sileceğiz. birde mezattaki o yukarıdaki tümü elektronik mini buzdolabı tarzı şeyler çok karmaşık duruyor o arayüzü daha kullanışlı ve kullanıcıyı yormayan bir hale getir ve ilan ver butonu kısmına da gerekli arayüz kullanışını ekle o kısım profosyonel bir şey olsun ek olarak ta ordan sohbete gidince hem yukarıda ilan hem altta ilana git var yukarıdaki sade gösterimi kaldır 2. olan kalsın o daha şık ve profsoynel duruyor şikayet etme vs de olsun .

- **Etkisi:**
  - `DormLocationsScreen`: `ReorderableListView.builder` + `SharedPreferences` ile basılı tutup sıralama; `En yakın durak` kaldırılması; 7 Malatya KYK yurdunun OSM / Yandex / GSB / MOTAŞ ile doğrulanmış gerçek adres & GPS koordinatları (`demo_backend.dart`, `seed.sql`, `full_setup.sql`, `0006_real_dorms_and_editable_ratings.sql`, `gsb_dorm_analyzer_test.dart`).
  - `MealsScreen` & `CoreRepo.rateMeal`: Öğrenci tarafından `Talep – İstek` sekmesi kaldırıldı; yıldız puanlama `upsert` + RLS `UPDATE` (`ratings_own_update`) ile sonradan değiştirilebilir yapıldı.
  - `modules.dart` & `SquareScreen`: `Ulaşım & Ring Saatleri` → `Ulaşım Saatleri`; `İkinci El & Eşya Devri` kaldırılarak `Mezat` altında birleştirildi.
  - `MezatScreen` & `MezatFormScreen` & `ChatScreen`: Karmaşık üst kategori şeridi yerine sade arama + `Filtre` alt penceresi, 4 kartlı profesyonel **Mezat İlanı Ver** ekranı, sohbet AppBar’ından sade `"İlan"` butonunun kaldırılıp şık **`İlana Git →`** kartının korunması ve belirgin **`Şikayet Et` / `İlanı Şikayet Et` / `Engelle`** aksiyonları eklendi (`44/44` test geçti).

### Prompt 59–64 — `2026-12-25`
> mezatta aldığımız gizli iletişim doğrulaması nedir ... numarayı kaldır bence ... yukarıda bayrak ikonu da şikayet ediyor sağdaki 3 nokta da şikayet ediyor burada bir ikili işlem var ... yemek menüsünde değiştirmek için yıldıza dokun yazısını kaldır ... gsb wifi ekranında yukarıda sürekli dönen mesajlar olmasın kullanıcı şifrele ve gsb wifiye bas dedikten sonra ekranda bizim ikonumuz dönebilir ... toplu formda karmaşayı düzelt hesap doğrulaması kuralını kaldır anonim form ve anonim yorum olsun ... apk çıkar v6 + commit pushla `anonim bilgisi eklendi`.

- **Etkisi:** Mezat telefon zorunluluğu/alanı kaldırıldı ve şikayet giriş noktası tekilleştirildi; yemek menüsündeki gereksiz ipucu kaldırıldı; GSB Wi-Fi bekleme akışına dönen kurumsal logo eklendi; Toplu Forum doğrulama kısıtı kaldırılarak hem konu hem kalıcı yorum için **Anonim** seçeneği getirildi (`v6.apk`, commit `anonim bilgisi eklendi`).

### Prompt 65–74 — `2026-12-25 / 2026-12-26`
> yarışmalar widgetını geliştir eFootball düzenle (ödül, ücretli/ücretsiz, kontenjan, eleme ağacı, 20:00–00:00 3 saat önerisi + 1 karşı teklif + 22:00→23:30 atama, ev sahibi 8 haneli oda kodu + 10 dk hükmen, 10–15 dk maç + mükemmel moral + uzatma/penaltı açık, bağlantı kopmasında +10 dk uzatmalı 1 tekrar maç + 2. maç saati, 10–40 dk oylama + zıt sonuç SS + şikayet) ... Clash Royale yakında, Kahoot/PES kaldır, eFootball logosu ... test olayını kaldır canlıya al ... admin tarafına eFootball yönetim paneli (ilk kaç derece 1/2/3, fiyat, kontenjan, normal ad + eFootball kullanıcı adı, zıt sonuçlar ve şikayetler ayrı listeli) ... maçtan çekil butonu ... GENEL/EŞLEŞMELER/MAÇIM ayrımı ... commit `yarışmalar widget ı geliştirmesi`.

- **Etkisi:** `efootball_store.dart`, `efootball_screens.dart`, `competitions_hub.dart`, `arena_ui.dart`, `admin_efootball_panel.dart`, `admin_content_tab.dart`, `efootball_test.dart` ve tema/dil `SharedPreferences` kalıcılığı tamamlandı; tüm öğrenci test kısayolları kaldırıldı ve Admin eFootball Paneli canlıya alındı (`8b8c4bc`).

### Prompt 75–79 — `2026-12-26`
> 64 kişilik eleme ağacını FİNAL YOLU koyu elektrik mavisi temada (sağ/sol simetrik, ev/uçak ikonu, tam ekrana sığdır + iki parmakla yakınlaştır, kendi ismin altın vurgulu) tasarla ... ulaşım kısmında internet yokken tarife göstermesin "İnternet bağlantınızı kontrol edin" uyarısı versin, internet olunca canlı veriden devam etsin; açılışta arka planda konum izni alıp en yakın durakları önceden hazırlasın ... commit `motas_performans_arttırma`.

- **Etkisi:** `TransportPreloadService` + `StudentShell.initState` arka plan konum/hat ön yüklemesi, `MotasLiveService.checkInternet()` ve `TransportScreen` çevrimdışı koruma + otomatik bağlantı kurtarma (`1dc3681`), `InteractiveViewer` + `★ Sen` altın vurgulu **FİNAL YOLU** simetrik eleme ağacı tamamlandı (`60/60` test geçti).

### Prompt 80–84 — `2026-12-26`
> eFootball mobil turnuvası kartı ve iç ekranları (GENEL • EŞLEŞMELER • MAÇIM + başvuru/kurallar/maç odası pencereleri beyaz okunaklı metinle) oyunun neon lacivert/camgöbeği/pembe temasına geçir, EŞLEŞMELER'e basınca dokunarak atlanmayan `EŞLEŞMELER` kayan perde geçişi (1450 ms) ve dolu 64'lü fikstür önizlemesi göster ... commit `yarışmalar efootbal animasyon revize` + `26.12.2026.apk` + PDD güncellemesi.

- **Etkisi:** `competitions_hub.dart`, `efootball_screens.dart` (`_efootballTheme`, `_efThemedScope`, `_EfootballCurtainOverlay`, 64 kişilik örnek önizleme), `arena_ui.dart` güncellendi (`66c0742`); `26.12.2026.apk` (`68.2 MB`) üretildi ve tüm geliştirmeler PDD'ye (`15`, `18`, `00-kullanici-prompt-gunlugu`, `00-BASLA-BURADAN`) işlendi.

### Prompt 85–95 — `2026-12-26 / 2026-12-27`
> gerçek bildirim sistemi işine başlayalım artık bence uygulama kapalıykende kullanıcıya bildirim gönderilmemiz lazım ... kahvaltı ve akşam yemeği (15.50) menü bildirimi, forum yorum/beğeni, mezat/becayiş, yarışma/eşleşme bildirimleri, `📣 Yönetim Duyurusu`, bildirimleri tek tek silme ve tümünü okundu işaretleme, formlarda yoruma cevap yazabilme ve yeni form açarken güven skoru uyarısı ... yakındaki cihazlar iznini kaldır, ulaşım ekranı giriş sonrası arka planda hazır çizilsin ... ilk girişte TC ve GSB şifresini kaldır, yurdu konumdan kilitli al, Beydağı B Blok konumunu Kaşifler Sokak'a düzelt, kayıt sonrası bölüm formunu ve profildeki bloğu kaldır, yurt yanına Talep Et butonu koyup admin Gelen Talepler -> Yurt Talepleri akışına bağla ... Meydan'dan Yetenek'i kaldır (Toplu Forum, Mezat, Mekan), Sohbetlerim'de kategori rozeti göster ve tüm koyu mod yazılarını düzelt ... Flutter performans/hız/ölçeklenebilirlik optimizasyonlarını uygula ve PDD'ye işleyip `yurtkonum ve login revizesi` olarak commit pushla.

- **Etkisi:**
  - **FCM & Bildirimler (`0011..0013`, `send-push/index.ts`, `PushNotificationService`, `NotificationsScreen`):** Firebase FCM HTTP v1 Edge Function + Database Webhook kuruldu; `07:15`/`15:50` tekil yemek cron’u, forum yorum/yanıt/beğeni, mezat/becayiş, turnuva/eşleşme ve `📣 Yönetim Duyurusu` push bildirimleri devreye alındı; tekil silme, tümünü okundu işaretleme ve forum yorum yanıtı/güven skoru uyarısı eklendi (`19-fcm-push-and-notifications.md`).
  - **Konum Kilitli Kayıt & Yurt Talepleri (`0014`, `0015`, `login_screen.dart`, `main.dart`, `profile_screen.dart`, `admin_shell.dart`, `MainActivity.kt`):** TC ve GSB şifresi ile `ProfileSetupScreen` zorunluluğu ve Profil Blok alanı kaldırıldı; `NEARBY_WIFI_DEVICES` izni temizlendi, taze `15 sn / 50 m` GPS ve Beydağı B Kaşifler Sokak (`38.340155, 38.419328`) koordinatı uygulandı; Profil `Talep Et` + Admin `Yurt Talepleri` onay/red akışı eklendi (`20-location-locked-registration-and-dorm-requests.md`).
  - **Meydan, Koyu Mod, MOTAŞ Ön Yükleme & Performans:** `Yetenek` kaldırılarak `Toplu Forum → Mezat → Mekan` sıralaması kuruldu; `Sohbetlerim` rozetleri ve tam koyu mod kontrastı düzeltildi; `StudentShell` gizli `MotasLiveGpsCard` ön ısıtması, `Future.wait` paralel başlangıç, `motas_live_service.dart` istek tekilleştirme, `_AuraSkeletonLoading`, `cacheWidth` ve `280 ms` arama debounce ile **65/65 test geçti** (`21-meydan-dark-mode-and-performance.md`).

### Prompt 96–105 — `2026-12-27 / 2026-12-28`
> ilk kayıtta yurdu kullanıcı doğrudan seçsin ve temamıza uygun pencere olsun ... TÜGVA, Ayşe Kurel, Sultanlar Sarayı yurtlarını ekle ... kayıt/giriş sonrası form temizlensin ... sol 3 çizgiye Engellenen Kullanıcılar ve tüm şikayetlere SS desteği ekle ... eFootball açıklarını kapatıp SS'i zorunlu yap, liyakat puanı düşürmeyi admin kararına bırakıp <=50'yi okuyucu modu yap ... ulaşımdaki 1 dk gecikmeyi, uzun dönen refresh'i çöz, haritayı netleştirip gidiş/dönüş + bitenleri en alta sırala ve PDD'ye yaz.

- **Etkisi:**
  - **Kayıt, 10 Yurt & Gizlilik (`0016`, `0017`, `login_screen.dart`):** `_DormPickerSheet` (Tümü/Erkek/Kız filtreli) eklendi; `TÜGVA Erkek`, `Ayşe Kurel Erkek`, `Sultanlar Sarayı Kız` yurtları tüm sisteme işlendi; kayıt/giriş/sekme geçişinde `_clearAuthFields()` eklendi.
  - **Engellenen Kullanıcılar, SS & Dinamik Liyakat Puanı (`0018`, `0019`, `blocked_users_screen.dart`, `admin_trust_score_sheet.dart`):** Sol Drawer’a `Engellenen Kullanıcılar` eklendi; ortak `reportDialog` opsiyonel SS + eFootball itiraz/şikayet zorunlu SS + rematch açığı kapatması yapıldı; Admin esnek puan düşürme/iade/geri alma ve `<= 50` **Okuyucu Modu** (`guardTrustAction`) devreye alındı (`31cbe44`).
  - **MOTAŞ Direct HTTP & Harita UX (`motas_live_gps_panel.dart`, `transport_preload_service.dart`, `transport_screen.dart`):** `MotasDirectApi` (~300 ms doğrudan HTTP), 15 sn arka plan tazeleme, `preserveLive` koruması, 3 sn spinner tavanı, `retinaMode` + `16.5` zoom + yürüme çizgisi + `Gidiş/Dönüş • ~X m` rozeti ve dakikaya göre (`Bitti` en altta) sıralama tamamlandı (`22-motas-direct-http-and-map-ux.md`).




### Prompt 106–116 — `2026-12-28 / 2026-12-29`
> admin rolünü temizle (yalnızca admin ve öğrenci kalsın) ... yemek menüsü tarih renklerini koyu moda uyarla, izin sayacı & notları ve sabitlenen kısayolları kaldır ... forum yorumlarına şikayet + instagram tarzı yanıtları gör ekle, yurt konumlarına kız/erkek filtresi ekle, forum ve mezata 3 seviyeli yurt kapsamı (tümü / kız-erkek yurtları / yurdum) ve ortak filtre penceresi ekle, mekanlara arama + isimsiz şikayet + admin şikayet sekmesi ekle, tüm meydan ilan açma butonlarını kompakt yap ve güven skoru uyarısı koy, sohbet ekranına tek desenli başlık + meydan sağ üstüne okunmamış sohbet rozeti ekle ... eFootball tur takvimini (1. tur D+1, sonraki turlar admin onaylı bugün/yarın), sahte oda kodu SS itirazını, atomik supabase kilidini (`0022`), kalıcı önceki turnuva kazananlarını ekle, mezata gerçekçi veriler yükle (`seed_realistic_mezat.sql`), apk çıkar ve PDD `docs/prompts/` altında düzenle.

- **Etkisi:**
  - **Meydan, Forum, Mezat, Mekan & Sohbet (`0021`, `seed_realistic_mezat.sql`, `24-forum-mezat-places-chat-and-ux.md`):** `İzin Sayacı & Notlarım` ve `Sabitlenen Kısayollar` kaldırıldı; Forum/Mezat 3 seviyeli görünürlük + ortak `Filtre` alt penceresi, Instagram tarzı yanıt aç/kapat, `CompactActionFab`, `TrustScoreWarningBanner`, Mekan şikayet + Admin `Şikayet` sekmesi ve Sohbet okunmamış rozeti/takibi eklendi.
  - **eFootball Tur, Atomik Kilit & Şampiyonlar (`0022`, `25-efootball-rounds-concurrency-and-champions.md`):** `save_efootball_tournament_atomic` (`FOR UPDATE` + `version`), Admin kontrollü sonraki tur başlatma, sahte oda kodu SS itirazı, kalıcı `Daha Önceki Turnuva Kazananları` ve `cepteYURT-2026-12-29.apk` derlendi (**69/69 test**); tüm promptlar `docs/prompts/` altında alt klasörlere bölündü.
