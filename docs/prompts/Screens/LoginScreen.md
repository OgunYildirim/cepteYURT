# PDD Ekran Promptu — `LoginScreen` (Giriş, Kayıt ve Malatya Konum Doğrulama)

## Amaç
`cepteYURT` uygulamasına giriş, kayıt ve şifre sıfırlama akışlarını Malatya GSB yurt ağına özel konum doğrulama ile birlikte hatasız ve güvenli biçimde inşa etmek.

## Ekran Yapısı ve Durum Yönetimi
- **Sekmeler / Modlar:** `Giriş Yap`, `Kayıt Ol`
- **Giriş Yap:**
  - E-posta / şifre alanları, şifre göster/gizle ikonu.
  - "Beni Hatırla" veya oturum yenileme sonrası otomatik rol yönlendirmesi (`admin` → `AdminShell`, `student` → `StudentShell`).
- **Kayıt Ol (3 Adımlı Mantıksal Akış):**
  1. **Malatya Konum Doğrulama:**
     - Kullanıcının GPS konumu alınır ve Malatya il sınırları içinde olup olmadığı doğrulanır.
     - Önemli Kural: Konum doğrulaması otomatik yurt ataması yapmaz; yalnızca kullanıcının Malatya'da olduğunu onaylar.
  2. **Yurt Seçimi:**
     - Temaya uyumlu, aranabilir/şık alt sayfa (Bottom Sheet) penceresinden Malatya'daki GSB ve özel öğrenci yurtları listelenir (Battalgazi, Eşref Bitlis, İlhan Akıncı, Somuncu Baba, Beydağı, İbn-i Sina, Yeşilyurt, Hekimhan, TÜGVA Erkek Öğrenci Yurdu, Ayşe Kurel Erkek Öğrenci Yurdu, Sultanlar Sarayı Kız Öğrenci Yurdu vb.).
     - Seçilen yurt adı ve cinsiyet tipi (`erkek` / `kiz`) kayıt payload'una bağlanır.
  3. **Hesap Bilgileri ve Temizlik:**
     - Ad Soyad, e-posta, şifre, isteğe bağlı `.edu.tr` doğrulaması.
     - **Kritik Güvenlik/UX Kuralı:** Kayıt başarıyla tamamlandığında veya ekrandan çıkıldığında tüm kayıt formundaki `TextEditingController` alanları (kullanıcı adı, e-posta, şifre) anında temizlenir; bir sonraki kullanıcı aynı cihazdan girdiğinde önceki bilgiler kesinlikle ekranda kalmaz.

## Hata ve Sınır Durumları
- GPS kapalı veya izin reddedilmişse kullanıcıya ayarlara yönlendiren açık Türkçe mesaj gösterilir.
- Geçersiz e-posta / zayıf şifre durumunda inline doğrulama hatası verilir.
- Supabase Auth hataları (`already registered`, `invalid login credentials`) kullanıcı dostu Türkçe mesajlara çevrilir.

## İlgili Referanslar
- `Security/Authentication.md`
- `Rules/DormAndGsbRules.md`
- `Modules/Student/base.md`
