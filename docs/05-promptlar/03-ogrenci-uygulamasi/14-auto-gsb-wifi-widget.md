# Prompt 14 — Otomatik GSB Wi-Fi Bağlantı Widget’ı

- **Sıra:** 14
- **Bağımlılık:** `03-authentication-and-roles.md`, `04-student-shell-home-services.md`
- **Hedef Dosyalar:** `GsbCredentialVault.kt`, `GsbPortalActivity.kt`, `MainActivity.kt`, `AndroidManifest.xml`, `lib/core/gsb_wifi_service.dart`, `lib/features/modules/gsb_wifi_connect_screen.dart`, `lib/features/home/home_screen.dart`, `lib/features/modules.dart`

---

## Geliştiricinin Verdiği Ham Prompt (Birebir)

> "bir de bir widget daha ekleyeceğiz otomatik GSB Wifi bağlanma eklentisi oluyor ya biz normalde gsb wifi ye bağlanmak için dakikalarca kullanıcı adı şifre doldurma ekranını bekliyoruz ama uygulamamızda tıklayınca otomatik gsb wifi bağlayan bir şey olsa ilk bağlanmada kullanıcıdan gsb wifi için tc ve şifre doldurulması gerekiyor fakat o ekranın otomatik kullanıcıya düşmesi çok uzun sürüyor bizde o widgeta tıklayınca kullanıcıyı o ilgili sayfaya götürüp ilk girişi ise eğer tc ve şifresini isteyeeceğiz ve otomatik bağlanacak burada kullanıcıya verilerinin bizler taraından görünmediğini söyle ve ek olarak sadece ilk girişte bilgileriniz istenecektir sonrasında buradan otomatik gsb wifiye bağlanaiblirsiniz şeklinde bir mesaj akan bir mesaj kullanıcıya örneğin gsb wifi ağına bağlanılıyor lütfen bekleyin gibisinden kullanıcıya bekleme aşamasında bilgilendirici şeyler olsun . bunuda pdd ye ekle ve commit oalrak otomatik gsb wifi widget ı yaz."

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
**cepteYURT** uygulamasına Ana Sayfa ve Hizmetler kataloğunda yer alan **Otomatik GSB Wi-Fi Bağlantı** kart widget’ını ve native Android portal ekranını ekle.

### 1. Android Şifreli Kasa (`GsbCredentialVault.kt`)
- `AndroidKeyStore` üzerinden `AES/GCM/NoPadding` (256-bit) anahtarı oluştur (`cepteyurt_gsb_vault_key`).
- T.C. Kimlik No ve GSB Wi-Fi şifresini yalnızca cihazda `MODE_PRIVATE` SharedPreferences içinde şifreli olarak sakla; hiçbir dış sunucuya veya log’a yazma.
- `hasCreds`, `save`, `load`, `clear` metotlarını `tr.gov.cepteyurt/wifi` `MethodChannel` üzerinden Dart’a aç.

### 2. Yerel Portal Ekranı (`GsbPortalActivity.kt`)
- `android.app.Activity` (`Theme.Material.Light.NoActionBar`) ile ek `appcompat` bağımlılığı gerektirmeden `https://wifi.gsb.gov.tr/` adresini aç.
- `ConnectivityManager.bindProcessToNetwork(wifiNet)` ile süreci mümkünse doğrudan aktif Wi-Fi ağına bağla ki portal mobil veride takılmasın.
- SSL hatalarını asla geçme (`handler.cancel()`).
- Otomatik doldurmayı yalnızca `https://wifi.gsb.gov.tr` üzerinde çalıştır; CAPTCHA algılanırsa işlemi durdur ve kullanıcıya ekrandan tamamlaması mesajını göster.

### 3. Flutter Widget & Ekran (`gsb_wifi_connect_screen.dart`)
- **`GsbWifiConnectCard`:** Ana Sayfa’da tek dokunuşla `GsbWifiConnectScreen` açar.
- **Akan Bilgilendirici Şerit:** `Timer.periodic(3 sn)` + `AnimatedSwitcher` ile bekleme/bilgilendirme mesajları döner (*"GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin..."* vb.).
- **Açık Gizlilik Notu:** Bilgilerin uygulama ekibince görülmediği, sunucuya gönderilmediği ve yalnızca ilk girişte istendiği belirgin şekilde yazılır.
- **İki Durum:** Kayıt yoksa 11 haneli T.C. + şifre formu (`Şifrele ve GSB Wi-Fi’ye Bağlan`); kayıt varsa tek dokunuşla **`GSB Wi-Fi’ye Otomatik Bağlan`** ve **`Kayıtlı Bilgileri Sil`**.
- Yedek olarak **`wifi.gsb.gov.tr Aç`** ve **`Wi-Fi Ayarları`** butonları ekle.
````
