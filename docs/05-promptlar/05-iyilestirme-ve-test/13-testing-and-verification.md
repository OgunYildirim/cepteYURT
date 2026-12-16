# Prompt 13 — Test, Güvenlik Doğrulaması ve Canlı Supabase Geçiş Rehberi

- **Sıra:** 13 / 13
- **Bağımlılık:** Tüm önceki prompt’lar
- **Hedef Dosyalar:** `test/widget_test.dart`, Supabase Dashboard / canlı test ortamı

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** projesinin otomatik testlerini, kod kalitesi analizini ve canlı Supabase veritabanına geçiş öncesi güvenlik doğrulama senaryolarını hazırla ve uygula.

### 1. Widget ve Navigasyon Testi (`test/widget_test.dart`)
`ProviderScope(retry: (_, _) => null, child: CepteYurtApp())` üzerinde:
1. Başlangıç ekranında `cepteYURT`, `Giriş Yap`, `İlk Kayıt` ve `Personel / Yönetici Girişi` görünmeli.
2. `İlk Kayıt` sekmesinde GSB Wi-Fi bağlı değilken kayıt **engellenmeli** ve uyarı gösterilmeli; `gsbWifiStatusProvider` bağlı olarak override edildiğinde `.edu.tr` + şifre + şifre tekrar ile **6 haneli tek kullanımlık kod (OTP)** adımı açılmalı.
3. `Giriş Yap` sekmesinde GSB Wi-Fi kapalı olsa dahi e-posta + şifre ile giriş yapılabilmeli.
4. `Personel / Yönetici Girişi` tıklandığında `cepteYURT Yönetim` (`StaffLoginScreen`) açılmalı; GSB Wi-Fi kontrolü **olmadan** kullanıcı adı (örn. `yonetici`, `memur.ilhanakinci`) + şifre ile giriş yapılabilmeli.
5. Hiçbir ekranda `DEMO:`, `Demo`, `Önizleme` veya `Simülasyon` etiketi görünmemeli.
6. `StudentShell` açıldığında `Hoş geldin` ve 4 sekme (`Ana Sayfa`, `Hizmetler`, `Meydan`, `Profil`) görünmeli.
7. `StaffShell` açıldığında `Gelen Talepler` ve 3 sekme (`Talepler`, `Duyuru & Tesis`, `Yemek & Kantin`) görünmeli; `Yetki & Rol` **görünmemeli**.
8. `AdminShell` açıldığında `Genel Bakış & İstatistik` ve 4 sekme görünmeli; `Yurtlar` sekmesinde 7 güncel Malatya yurdu (`Eşref Bitlis Kız Öğrenci Yurdu`, `Malatya Kız Öğrenci Yurdu`, `Gözde Kız Öğrenci Yurdu`, `İlhan Akıncı Erkek Öğrenci Yurdu`, `Beydağı A Blok Erkek Öğrenci Yurdu`, `Beydağı B Blok Erkek Öğrenci Yurdu`, `Battalgazi Erkek Öğrenci Yurdu`) eksiksiz görünmeli.

### 2. Çalıştırılacak Komutlar
- `dart analyze` → `No issues found!`
- `flutter test` → `All tests passed!`

### 3. Canlı Supabase Geçiş & Güvenlik Kontrol Listesi
Canlıya geçişte sırayla doğrulanacak maddeler:
1. **Proje & Şema:** Yeni Supabase projesinde `0001_schema.sql` → `0002_logic.sql` → `0003_rls_storage.sql` → `seed.sql` hatasız çalışmalı (39 tablo, 13 ENUM oluşmalı).
2. **SMTP & OTP:** Supabase Auth → Email Templates 6 haneli `{{ .Token }}` OTP kodunu göndermeli; `.edu.tr` dışı e-posta ile kayıt denemesi `enforce_signup_domain` tarafından reddedilmeli.
3. **Personel Daveti:** `staff_invites` tablosuna ilk `admin` ve `staff` e-postaları eklenmeli; girişte doğru panel (`AdminShell` / `StaffShell`) açılmalı.
4. **RLS Negatif Testleri (Zorunlu):**
   - Yurt memuru JWT’si ile `swap_listings`, `community_posts`, `messages`, `places` sorgulandığında **0 satır** dönmeli.
   - Erkek yurt öğrencisi JWT’si ile kız yurdu becayiş ilanı **görünmemeli**.
   - Anonim şikayet (`is_anonymous = true`) memurun `staff_tickets` sorgusunda `requester_name = NULL` ve `room_no = NULL` dönmeli.
   - Öğrenci `profiles.role = 'admin'` UPDATE isteği gönderdiğinde rolü `'student'` olarak kalmalı.
   - Aynı öğrenci 2 farklı çamaşır makinesinde `start_laundry` çağırdığında 2. çağrı hata döndürmeli.
5. **Kargo Teslimat Kodu İyileştirmesi:** Canlıya geçerken teslimat kodunun `community_posts.payload` içinde saklanması yerine yalnızca onay anında doğrudan özel sohbet mesajı olarak girilmesi/ayrı özel tabloya taşınması tercih edilmelidir.
6. **Realtime & `pg_cron`:** İki farklı cihazda çamaşırhane geri sayımı, sohbet mesajı ve duyuru bildirimi canlı doğrulanmalı; `cron.job` içinde `laundry_tick` ve `cleanup_expired` aktif olmalı.
7. **Yayın Derlemesi:** `flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
````
