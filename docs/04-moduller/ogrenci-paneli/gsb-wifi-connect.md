# Modül: Otomatik GSB Wi-Fi Bağlantı Widget’ı (`gsb-wifi-connect`)

- **Amaç:** Android cihazlarda `wifi.gsb.gov.tr` giriş ekranının gecikmeli açılma sorununu gidermek; öğrencilerin Ana Sayfa’dan tek dokunuşla resmi GSB Wi-Fi yetkilendirme sayfasına ulaşmasını ve ilk girişte girdikleri bilgileri yalnızca kendi cihazlarında şifreli saklayarak sonraki bağlantıları hızlandırmasını sağlamak.
- **İlgili Dosyalar:**
  - `lib/features/modules/gsb_wifi_connect_screen.dart` (`GsbWifiConnectCard`, `GsbWifiConnectScreen`)
  - `lib/core/gsb_wifi_service.dart` (`gsbPortalUrl`, `isValidTcKimlikNo`, `hasPortalCreds`, `savePortalCreds`, `clearPortalCreds`, `openWifiSettings`, `openGsbPortal`)
  - `android/app/src/main/kotlin/tr/gov/malatyayurt/malatya_yurt/GsbCredentialVault.kt` (**Android KeyStore `AES/GCM/NoPadding`**)
  - `android/app/src/main/kotlin/tr/gov/malatyayurt/malatya_yurt/GsbPortalActivity.kt` (`bindProcessToNetwork`, SSL doğrulamalı `WebView`, CAPTCHA kontrollü otomatik doldurma)
  - `android/app/src/main/kotlin/tr/gov/malatyayurt/malatya_yurt/MainActivity.kt`
  - `android/app/src/main/AndroidManifest.xml`
- **Gizlilik ve Güvenlik Kuralları:**
  1. T.C. Kimlik Numarası ve GSB Wi-Fi şifresi **bizim sunucularımıza (Supabase vb.) asla gönderilmez ve tarafımızca görülmez**.
  2. Bilgiler yalnızca cihazda `AndroidKeyStore` anahtarıyla `AES/GCM/NoPadding` şifrelenerek `MODE_PRIVATE` alanda saklanır.
  3. SSL sertifika hataları asla atlanmaz (`handler.cancel()`).
  4. Otomatik doldurma yalnızca `https://wifi.gsb.gov.tr` adresinde çalışır; CAPTCHA algılanırsa durur ve kullanıcıya doğrudan ekrandan tamamlaması bildirilir.
  5. Kullanıcı dilediği zaman **`Kayıtlı Bilgileri Sil`** butonuyla cihazdaki tüm bilgileri temizleyebilir.
- **Kullanıcı Deneyimi (Bekleme & Bilgilendirme):**
  - Üst bölümde 3 saniyede bir akan bilgilendirici mesaj şeridi yer alır (*"GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin..."*, *"Yetkilendirme sayfası hazırlanıyor (wifi.gsb.gov.tr)..."*, *"Yalnızca ilk girişte bilgileriniz istenir; verileriniz tarafımızca görülmez."* vb.).
  - İlk girişte T.C. Kimlik No (`11 hane`, `0` ile başlayamaz) ve şifre istenir; sonraki girişlerde tek dokunuşla **`GSB Wi-Fi’ye Otomatik Bağlan`** butonu görünür.
  - Yedek olarak **`wifi.gsb.gov.tr Aç`** ve **`Wi-Fi Ayarları`** butonları bulunur.
