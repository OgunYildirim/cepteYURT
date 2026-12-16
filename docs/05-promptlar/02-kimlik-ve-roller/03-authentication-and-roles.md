# Prompt 03 — Kimlik Doğrulama, Ayrı Giriş Ekranları ve Rol Yönlendirme

- **Sıra:** 3 / 13
- **Bağımlılık:** `01-project-setup.md`, `02-database-implementation.md`
- **Hedef Dosyalar:** `lib/main.dart`, `lib/features/auth/login_screen.dart`, `lib/features/auth/staff_login_screen.dart`, `lib/features/auth/profile_setup_screen.dart`, `lib/data/providers.dart`, `lib/data/repos.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** kimlik doğrulama ve rol bazlı yönlendirme katmanını geliştir. Öğrenci girişi ile Personel/Yönetici girişi **iki ayrı ekran** olmalıdır.

### 1. Ekranlar ve Akış
- **`LoginScreen` (`lib/features/auth/login_screen.dart` — Sadece Öğrenci):**
  - `cepteYURT` logosu, alt başlık *"Malatya Yurt Öğrencileri Platformu"* ve `"Öğrenci Kaydı ve Girişi"` rozeti.
  - E-posta doğrulaması: `.edu.tr` ile bitmiyorsa Türkçe hata göster ve gönderme.
  - 2 adımlı OTP akışı: `Doğrulama Kodu Gönder` (`signInWithOtp`) → 6 haneli büyük aralıklı kod alanı (`verifyOTP(type: OtpType.email)`).
  - Alt kısımda ayrı butona sahip **`Personel / Yönetici Girişi`** → `Navigator.push` ile `StaffLoginScreen` açılır.
  - Eğer `!AppConfig.isConfigured` ise ekranın altında kompakt **"Canlı Önizleme / Demo Modu"** kartı (`Öğrenci Paneli`, `Yurt Memuru`, `Sistem Yöneticisi` çipleri) göster.
- **`StaffLoginScreen` (`lib/features/auth/staff_login_screen.dart` — Memur & Yönetici):**
  - `#1E3A5F` lacivert-slate `AppBar` ve yönetim simgesi.
  - Kayıt seçeneği yoktur; *"Yalnızca sistem yöneticisi tarafından yetkilendirilmiş yurt memurları ve yöneticiler giriş yapabilir."* açıklaması yer alır.
  - Varsayılan mod: Kurumsal e-posta + şifre (`signInWithPassword`). Alt link ile OTP moduna geçilebilir (`Şifremi bilmiyorum, e-posta OTP ile gir`).
  - Giriş başarılı olunca `Navigator.of(context).popUntil((r) => r.isFirst)`.
- **`ProfileSetupScreen` (`lib/features/auth/profile_setup_screen.dart`):**
  - Hem zorunlu ilk kurulum (`edit = false`) hem profil düzenleme (`edit = true`) için kullanılır.
  - Alanlar: Ad Soyad (min 3 karakter), Bölüm, Sınıf (`Hazırlık..Doktora`), Kaldığın Yurt (7 yurt + `Kız/Erkek` etiketi), Blok (seçili yurda göre `blocksProvider`, yurt değişince blok sıfırlanır!), isteğe bağlı Oda Tipi (`tek/cift/uc/dort/diger`) ve Oda No.
- **`AuthGate` (`lib/main.dart`):**
  - `userIdProvider` yükleniyorsa splash göster; `null` ise `LoginScreen`.
  - Profil gelince `switch (p.role)`:
    - `UserRole.admin` → `AdminShell()`
    - `UserRole.staff` → `StaffShell()`
    - `UserRole.student` → `p.needsSetup ? ProfileSetupScreen() : StudentShell()`
  - Yalnızca Demo modunda üstte ince bir `_DemoRoleBanner` (Öğrenci / Yurt Memuru / Yönetici geçişi + kapatma `X`) göster.

### 2. Güvenlik ve Validasyon Kuralları
- `CoreRepo` metodları: `sendOtp`, `verifyOtp`, `staffSignIn`, `signOut`, `fetchProfile`, `updateProfile`.
- Öğrenci asla şifreli personel moduna geçerek hesap açmaya çalışmamalı; `StaffLoginScreen` ayrı rota olarak tutulmalıdır.
- `profileProvider` güncellenince `AuthGate` otomatik yeniden değerlendirilir.

### 3. Beklenen Test Senaryoları
- `.edu.tr` dışı e-posta ile `Doğrulama Kodu Gönder` hata toast’u vermeli.
- `Personel / Yönetici Girişi` butonuna basılınca `StaffLoginScreen` (`cepteYURT Yönetim`) açılmalı.
- Demo butonlarından `Öğrenci Paneli`, `Yurt Memuru` ve `Sistem Yöneticisi` sırasıyla 3 farklı Shell’i açmalı.
````
