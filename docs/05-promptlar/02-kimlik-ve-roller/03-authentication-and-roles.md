# Prompt 03 — Kimlik Doğrulama: GSB Wi-Fi İlk Kayıt, Mail/Şifre/OTP ve Personel Girişi

- **Sıra:** 3 / 13
- **Bağımlılık:** `01-project-setup.md`, `02-database-implementation.md`
- **Hedef Dosyalar:** `lib/main.dart`, `lib/core/gsb_wifi_service.dart`, `android/app/src/main/kotlin/.../MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `lib/features/auth/login_screen.dart`, `lib/features/auth/staff_login_screen.dart`, `lib/features/auth/profile_setup_screen.dart`, `lib/data/providers.dart`, `lib/data/repos.dart`, `supabase/migrations/*`

---

## Kullanıcı Gereksinimi (Ham Prompt Kaydı)

> "Login kısmı şöyle olacak: Öğrenciler ilk defa kayıt olabilmek için GSB Wi-Fi internetine bağlı olmalıdır. Bu GSB Wi-Fi ağına bağlı öğrenciler ilk kayıtta mail ve şifre ile kayıt/giriş sağlasın, mailine tek kullanımlık kod gelsin. GSB Wi-Fi harici bir ağdayken ilk kayıt olamayacaklar fakat GSB Wi-Fi ile kayıt olan birisi ondan sonraki girişlerinde rahatlıkla farklı ağda da olsa giriş yapabilmelidir. Admin ve memurlar direkt bizim atadığımız kullanıcı adı ve şifre ile giriş yapabilmeli, onlara harici bir kontrol koymamıza gerek yok."
>
> **Güncelleme (v2 — Prompt 25):** *"kullanıcılar girerken edu.tr mailine gerek yok eğer öğrenci isterse edu.tr ile kendini doğrulayabilmeli giriş şartı için gsb wifi ve konum malatya olması bizim için yeterlidir ."*

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** kimlik doğrulama, **GSB Wi-Fi + Malatya konum ilk kayıt kontrolü (v2)**, isteğe bağlı `.edu.tr` doğrulama rozeti ve rol bazlı yönlendirme katmanını geliştir. Öğrenci girişi/kaydı ile Personel/Yönetici girişi **iki ayrı ekran** olmalıdır.

### 1. GSB Wi-Fi ve Malatya Konum Servisi (`lib/core/gsb_wifi_service.dart` + Android `MethodChannel`)
- İzin verilen varsayılan SSID kalıpları: `GSBWIFI`, `GSB-WIFI`, `GSB_WIFI`, `GSB`, `KYKWIFI`, `KYK-WIFI`, `KYK_WIFI` (`app_settings.gsb_allowed_ssids` ve `gsb_network_rules`).
- Malatya coğrafi sınır kutusu: `37.80 ≤ lat ≤ 39.20`, `37.15 ≤ lng ≤ 39.15` (7 yurdun tamamı bu sınırlar içindedir).
- **Android Native Kanal (`tr.gov.cepteyurt/wifi`):** `MainActivity.kt` içinde `ConnectivityManager`, `WifiManager` ve `LocationManager` ile aktif Wi-Fi SSID, izin durumu, sistem konum servisi durumu ve güncel koordinat (`lat`, `lng`) bilgisini oku; `requestLocationPermission`, `openLocationSettings` ve `openAppSettings` metotlarını sun.
- **Sunucu Tarafı Güvenlik İlkesi:** İstemci `registered_via_gsb`, `registered_in_malatya`, `registered_wifi_ssid`, `registered_lat`, `registered_lng`, `registered_ip`, `edu_email`, `is_edu_verified` ve `username` alanlarını UPDATE ile değiştiremez (`trg_protect_profile_columns`). Canlı ortamda Supabase Edge Function HTTP istemci IP adresini `gsb_network_rules.allowed_cidrs` ile karşılaştırır.

### 2. Öğrenci Ekranı (`LoginScreen` — 2 Sekmeli: `Giriş Yap` / `İlk Kayıt`)
- `cepteYURT` logosu, alt başlık *"Malatya Yurt Öğrencileri Platformu"* ve 2’li `SegmentedButton`: **`Giriş Yap`** | **`İlk Kayıt`**. (Ekranda hiçbir `Demo`, `Önizleme` veya `Simülasyon` etiketi yer almaz.)
- **Sekme 1 — `Giriş Yap` (GSB Wi-Fi ve konum şartı YOK!):**
  - Herhangi bir e-posta + şifre ile farklı ağlardan da giriş yapılır (`signInWithPassword`).
  - İsteğe bağlı *"Şifremi unuttum / E-posta koduyla giriş"* bağlantısı.
- **Sekme 2 — `İlk Kayıt` (GSB Wi-Fi + Konum Malatya ZORUNLU, `.edu.tr` zorunlu DEĞİL!):**
  - Üstte canlı **GSB Wi-Fi + Malatya Konum Durum Kartı** (`GSB Wi-Fi` ve `Konum: Malatya` rozetleri + `Yeniden Kontrol Et`, izin eksikse `Konum İzni Ver`, GPS kapalıysa `Konumu Aç`).
  - Form alanları: E-posta adresi (herhangi bir geçerli e-posta), Şifre (en az 6 karakter), Şifre Tekrar.
  - **Kayıt Engeli:** GSB Wi-Fi veya Malatya konumu doğrulanmadıysa `"Kayıt Ol ve Kod Gönder"` butonu kilitlidir.
  - **OTP Doğrulama Adımı:** İkisi doğrulandığında `signUp` + `registered_via_gsb`, `registered_in_malatya`, `registered_wifi_ssid`, `registered_lat`, `registered_lng` metadata gönderilir; ardından 6 haneli doğrulama kodu onaylanır (`verifyOTP(type: OtpType.signup)`). E-posta `.edu.tr` ile bitiyorsa `is_edu_verified = true` otomatik açılır.
- **İsteğe Bağlı `.edu.tr` Doğrulama (`ProfileScreen`):** Normal e-posta ile kayıt olan öğrenciler dilerse profil ekranından `.edu.tr` adresini OTP ile doğrulayarak **`Doğrulanmış (.edu.tr)`** rozetini alabilir.

### 3. Personel / Yönetici Ekranı (`StaffLoginScreen`)
- **GSB Wi-Fi kontrolü YOK, `.edu.tr` kontrolü YOK, kayıt sekmesi YOK.**
- `#1E3A5F` lacivert-slate `AppBar` ve yönetim rozeti.
- Alanlar: **`Kullanıcı Adı veya Kurumsal E-posta`** + **`Şifre`**.
- Kullanıcı adı girildiyse (`@` içermiyorsa), repo `resolve_staff_email(p_identifier)` RPC’si (veya demo eşlemesi: `yonetici`, `memur.ilhanakinci`, `memur.esrefbitlis`) üzerinden kurumsal e-postayı bulup `signInWithPassword` çağırır.
- Giriş başarılı olunca `Navigator.of(context).popUntil((r) => r.isFirst)`.

### 4. `AuthGate` (`lib/main.dart`) ve `ProfileSetupScreen`
- `AuthGate`: oturum yoksa `LoginScreen`; `role == admin` → `AdminShell`; `role == staff` → `StaffShell`; `role == student` → eksikse `ProfileSetupScreen`, tamsa `StudentShell`.
- `ProfileSetupScreen`: Ad-Soyad, Bölüm, Sınıf, Yurt (7 Malatya yurdu), Blok, Oda Tipi / Oda No.

### 5. Beklenen Test Senaryoları
- Öğrenci `İlk Kayıt` sekmesinde GSB Wi-Fi bağlı değilken kayıt **engellenmeli** ve uyarı gösterilmeli.
- GSB Wi-Fi bağlıyken `.edu.tr` + şifre + şifre tekrar girilip 6 haneli OTP adımı açılmalı ve doğrulanınca kayıt tamamlanmalı.
- `Giriş Yap` sekmesinde GSB Wi-Fi **kapalıyken bile** e-posta + şifre ile giriş yapılabilmeli.
- `StaffLoginScreen` üzerinde **kullanıcı adı** (örn. `yonetici` / `memur.ilhanakinci`) + **şifre** ile ağ kısıtı olmadan doğrudan ilgili panele girilebilmeli.
````
