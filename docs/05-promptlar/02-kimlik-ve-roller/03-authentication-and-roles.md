# Prompt 03 — Kimlik Doğrulama: GSB Wi-Fi İlk Kayıt, Mail/Şifre/OTP ve Personel Girişi

- **Sıra:** 3 / 13
- **Bağımlılık:** `01-project-setup.md`, `02-database-implementation.md`
- **Hedef Dosyalar:** `lib/main.dart`, `lib/core/gsb_wifi_service.dart`, `android/app/src/main/kotlin/.../MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `lib/features/auth/login_screen.dart`, `lib/features/auth/staff_login_screen.dart`, `lib/features/auth/profile_setup_screen.dart`, `lib/data/providers.dart`, `lib/data/repos.dart`, `supabase/migrations/*`

---

## Kullanıcı Gereksinimi (Ham Prompt Kaydı)

> "Login kısmı şöyle olacak: Öğrenciler ilk defa kayıt olabilmek için GSB Wi-Fi internetine bağlı olmalıdır. Bu GSB Wi-Fi ağına bağlı öğrenciler ilk kayıtta mail ve şifre ile kayıt/giriş sağlasın, mailine tek kullanımlık kod gelsin. GSB Wi-Fi harici bir ağdayken ilk kayıt olamayacaklar fakat GSB Wi-Fi ile kayıt olan birisi ondan sonraki girişlerinde rahatlıkla farklı ağda da olsa giriş yapabilmelidir. Admin ve memurlar direkt bizim atadığımız kullanıcı adı ve şifre ile giriş yapabilmeli, onlara harici bir kontrol koymamıza gerek yok."

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** kimlik doğrulama, **GSB Wi-Fi ilk kayıt kontrolü** ve rol bazlı yönlendirme katmanını geliştir. Öğrenci girişi/kaydı ile Personel/Yönetici girişi **iki ayrı ekran** olmalıdır.

### 1. GSB Wi-Fi Ağ Doğrulama Servisi (`lib/core/gsb_wifi_service.dart` + Android `MethodChannel`)
- İzin verilen varsayılan SSID kalıpları: `GSBWIFI`, `GSB-WIFI`, `GSB_WIFI`, `GSB`, `KYKWIFI`, `KYK-WIFI`, `KYK_WIFI` (merkezi olarak `app_settings.gsb_allowed_ssids` ve `gsb_network_rules` ile yönetilir).
- `GsbWifiStatus`: `connected`, `ssid`, `message`, `isSimulated`.
- **Android Native Kanal (`tr.gov.cepteyurt/wifi`):** `MainActivity.kt` içinde `ConnectivityManager` / `WifiManager` kullanarak bağlı olunan Wi-Fi SSID bilgisini oku. `AndroidManifest.xml` içine `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `ACCESS_FINE_LOCATION` (Android 8–12 SSID okuması için) ve `NEARBY_WIFI_DEVICES` izinlerini ekle.
- **Eşleşme Kuralı:** `ssid` büyük harfe çevrilip boşluk/tire/altçizgi normalize edildikten sonra `GSBWIFI`, `KYKWIFI`, `GSB` veya `KYK` kalıbıyla başlıyorsa bağlantı geçerlidir.
- **Web / Masaüstü / Simülasyon Davranışı:**
  - Canlı modda tarayıcı SSID okuyamadığı için mobil uygulama veya backend IP/CIDR kontrolü gerekir; net bilgilendirme mesajı göster.
  - Yalnızca `!AppConfig.isConfigured` (Demo / Önizleme modu) iken kayıt sekmesinde sunum/test amaçlı **"GSB Wi-Fi Bağlantı Simülasyonu (Demo)"** anahtarı göster; böylece hem *engellenen harici ağ* hem *izin verilen GSB Wi-Fi ilk kayıt* senaryosu tek tıkla test edilebilir.
- **Sunucu Tarafı Güvenlik İlkesi:** İstemci `registered_via_gsb`, `registered_wifi_ssid`, `registered_ip` ve `username` alanlarını UPDATE ile değiştiremez (`trg_protect_profile_columns`). Canlı ortamda Supabase Edge Function (`student-register`) HTTP istemci IP adresini `gsb_network_rules.allowed_cidrs` ile karşılaştırarak isteği sunucu tarafında da doğrular.

### 2. Öğrenci Ekranı (`LoginScreen` — 2 Sekmeli: `Giriş Yap` / `İlk Kayıt`)
- `cepteYURT` logosu, alt başlık *"Malatya Yurt Öğrencileri Platformu"* ve 2’li `SegmentedButton`: **`Giriş Yap`** | **`İlk Kayıt`**.
- **Sekme 1 — `Giriş Yap` (GSB Wi-Fi şartı YOK!):**
  - E-posta + Şifre ile herhangi bir ağdan (mobil veri, ev Wi-Fi, yurt Wi-Fi) giriş yapılır (`signInWithPassword`).
  - *"GSB Wi-Fi ile bir kez kayıt olduysan farklı ağlardan da giriş yapabilirsin."* bilgi notu.
  - *"Şifremi unuttum, e-posta koduyla sıfırla"* akışı (isteğe bağlı OTP recovery).
- **Sekme 2 — `İlk Kayıt` (GSB Wi-Fi ZORUNLU!):**
  - Üstte canlı **GSB Wi-Fi Durum Kartı** (bağlıysa yeşil `✓ GSB Wi-Fi doğrulandı: [SSID]`, bağlı değilse kırmızı `✕ İlk kayıt için GSB Wi-Fi ağına bağlı olmalısınız` + `Yeniden Kontrol Et` butonu).
  - Form alanları: Üniversite E-postası (`.edu.tr`), Şifre (en az 6 karakter), Şifre Tekrar.
  - **Kayıt Engeli:** GSB Wi-Fi bağlı değilse `"Kayıt Ol ve Kod Gönder"` butonu pasif / uyarı verir ve istek gönderilmez!
  - **OTP Doğrulama Adımı:** GSB Wi-Fi doğrulandığında `signUp(email, password, data: {'registered_via_gsb': true, 'registered_wifi_ssid': ssid})` çağrılır; ardından 6 haneli tek kullanımlık doğrulama kodu alanı açılır (`verifyOTP(type: OtpType.signup)`).
  - Kod onaylandığında hesap `is_verified = true` ve `registered_via_gsb = true` olur; profil kurulumuna yönlendirilir.
- Alt kısımda ayrı **`Personel / Yönetici Girişi`** butonu → `StaffLoginScreen`.
- Yalnızca `!AppConfig.isConfigured` iken altta kompakt **Canlı Önizleme / Demo Modu** kartı yer alır.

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
