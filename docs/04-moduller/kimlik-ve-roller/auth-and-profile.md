# Modül: Kimlik Doğrulama ve Profil (`auth-and-profile`)

- **Amaç:** Öğrencilerin ilk kaydını yalnızca yurt **GSB Wi-Fi** ağına bağlıyken `.edu.tr` + şifre + tek kullanımlık e-posta kodu (OTP) ile doğrulayarak güvenliği sağlamak; kayıt sonrası girişleri her ağdan mail+şifre ile kolaylaştırmak; yurt memuru ve yöneticilere atanmış **kullanıcı adı + şifre** ile doğrudan erişim sunmak.
- **İlgili Dosyalar:** `lib/main.dart`, `lib/core/gsb_wifi_service.dart`, `android/app/src/main/kotlin/tr/gov/malatyayurt/malatya_yurt/MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `lib/features/auth/login_screen.dart`, `lib/features/auth/staff_login_screen.dart`, `lib/features/auth/profile_setup_screen.dart`, `lib/features/profile/profile_screen.dart`.
- **Veri Modelleri:** `UserRole`, `Profile` (`username`, `registeredViaGsb`, `registeredWifiSsid`, `isBlocked`), `PublicProfile`, `StaffInvite` (`username`), `GsbWifiStatus`.
- **Veritabanı Nesneleri:** `auth.users`, `public.profiles`, `public.staff_invites`, `public.gsb_network_rules`, `public.app_settings` (`gsb_enforce_registration`, `gsb_allowed_ssids`), `trg_enforce_signup_domain`, `trg_handle_new_user`, `trg_protect_profile_columns`, `resolve_staff_email(text)`, `public_profiles` görünümü.
- **İş Kuralları:**
  1. **Öğrenci İlk Kayıt:** `GSB Wi-Fi` bağlantısı zorunludur (`GsbWifiService`). `.edu.tr` e-posta + şifre (≥6 karakter) + şifre tekrarı sonrası e-postaya 6 haneli tek kullanımlık doğrulama kodu (OTP) gönderilir. GSB Wi-Fi dışı ağdayken kayıt engellenir.
  2. **Öğrenci Tekrar Giriş:** Kayıt olmuş öğrenci sonraki tüm girişlerinde **herhangi bir ağdan** (mobil veri, ev Wi-Fi vb.) e-posta + şifre ile giriş yapabilir.
  3. **Memur & Yönetici Girişi:** Ayrı `StaffLoginScreen` ekranından yalnızca sistem yöneticisinin atadığı **kullanıcı adı (veya kurumsal e-posta) + şifre** ile giriş yapılır. GSB Wi-Fi veya `.edu.tr` kontrolü uygulanmaz.
  4. **Sunucu Güvenliği:** `protect_profile_columns` tetikleyicisi `role`, `is_verified`, `is_blocked`, `registered_via_gsb`, `registered_wifi_ssid`, `registered_ip` ve `username` alanlarını istemci güncellemesine kapatır. Canlı ortamda `gsb_network_rules.allowed_cidrs` üzerinden Edge Function IP doğrulaması uygulanabilir.
  5. **Profil & Yönlendirme:** `AuthGate`, `role` değerine göre `StudentShell` / `StaffShell` / `AdminShell` açar; eksik öğrenci profilinde `ProfileSetupScreen` zorunludur.
- **Native Android Servis (`MainActivity.kt` — `tr.gov.cepteyurt/wifi`):**
  - `getWifiInfo`: Aktif Wi-Fi bağlantısı (`TRANSPORT_WIFI`), izin durumu (`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` / Android 13+ `NEARBY_WIFI_DEVICES`), sistem konum servisi (`isLocationEnabled`), SSID (`WifiInfo` + `WifiManager` geri dönüşü) ve güncel koordinatları (`FUSED` / `GPS` / `NETWORK` + `getCurrentLocation` 4.5 sn zaman aşımı) birlikte döndürür.
  - `requestLocationPermission`, `openLocationSettings`, `openAppSettings` yardımcı metotları izin/GPS kapalıysa kullanıcıyı doğrudan ilgili sistem ayarına yönlendirir.
  - **Malatya Sınır Kutusu:** `37.80 ≤ lat ≤ 39.20`, `37.15 ≤ lng ≤ 39.15` (7 yurdun tamamı kapsama içindedir).
- **Test Senaryoları:** GSB Wi-Fi kapalıyken İlk Kayıt engellenmeli; GSB Wi-Fi açıkken `.edu.tr` + şifre + OTP akışı tamamlanmalı; GSB Wi-Fi kapalıyken Giriş Yap çalışmalı; `StaffLoginScreen` kullanıcı adı + şifre ile ağ kısıtı olmadan açılmalı.
