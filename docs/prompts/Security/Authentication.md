# Security / Authentication Prompt — cepteYURT

## Amaç
Öğrenci ve Admin giriş/kayıt akışlarının **GSB Wi-Fi + Malatya konum doğrulaması**, e-posta/şifre + 6 haneli OTP ve kalıcı oturum yönetimiyle güvenli biçimde kurulması.

## Detaylı PDD Promptu
```text
cepteYURT için kimlik doğrulama (Authentication) katmanını aşağıdaki kurallarla oluştur:

1. **Tek Giriş Ekranı & İki Akış (`LoginScreen`):**
   - **Giriş Yap:** Öğrenci e-posta + şifre  ile giriş yapar; Admin (`admin` / `admin@cepteyurt.com`) kullanıcı adı + şifre ile doğrudan giriş yapar.
   - **İlk Kayıt (Öğrenci):**
     - **Ağ & Konum Kilidi:** İlk kayıtta cihazın GSB Wi-Fi ağına (`GSBWIFI`, `GSB-WiFi`, `kyk_wifi`) bağlı olması ve Malatya il sınırları içinde GPS konumunun (`isInMalatya`) doğrulanması zorunludur.
     - **Yurt Seçimi:** Kullanıcı doğrudan temalı `_DormPickerSheet` (Tümü / Kız / Erkek filtreli) üzerinden 10 Malatya KYK/özel yurdundan kaldığı yurdu seçer.
     - **Bilgiler & OTP:** Ad Soyad, e-posta (`.edu.tr` zorunlu değil, `@gmail.com` kabul edilir) ve şifre girilir; 6 haneli e-posta OTP doğrulaması ile kayıt tamamlanır.
     - **Gizlilik:** Kayıt veya giriş tamamlandığında ya da sekmeler arası geçişte tüm form alanları (`_clearAuthFields`) temizlenir; önceki kullanıcının bilgileri ekranda kalmaz.

2. **İsteğe Bağlı `.edu.tr` Doğrulaması (`ProfileScreen`):**
   - Kayıt sonrası öğrenci dilerse Profil ekranından `_verifyEduDialog` ile `.edu.tr` adresine izole Supabase Auth istemcisi (`_isolatedAuthClient`) üzerinden 6 haneli OTP gönderip `verify_student_edu_email` RPC'si ile doğrulanmış öğrenci rozetini açabilir.

3. **Kalıcı Oturum (`SessionStorage`) & Güvenli Çıkış:**
   - Giriş yapan kullanıcının rolü ve profili `SharedPreferences` içinde saklanır (`SessionStorage`); uygulama açılışında oturum varsa `AuthGate` doğrudan `StudentShell` veya `AdminShell` açar.
   - Engellenen (`is_blocked = true`) hesaplar açılışta otomatik oturumdan düşürülür; çıkışta yerel oturum ve önbellek temizlenir.
```
