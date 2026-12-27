# Prompt 20 — Konum Kilitli Kayıt, Sadeleştirilmiş Giriş, Beydağı B Konum Düzeltmesi ve Yurt Değişim Talepleri

- **Sıra:** 20
- **Bağımlılık:** `03-authentication-and-roles.md`, `14-auto-gsb-wifi-widget.md`, `15-motas-live-transport-and-gps.md`
- **Hedef Dosyalar:** `lib/features/auth/login_screen.dart`, `lib/main.dart`, `lib/features/profile/profile_screen.dart`, `lib/features/admin/admin_shell.dart`, `android/app/src/main/kotlin/.../MainActivity.kt`, `supabase/migrations/0014_beydagi_b_location.sql`, `supabase/migrations/0015_dorm_change_requests.sql`, `supabase/seed.sql`, `supabase/full_setup.sql`, `lib/data/demo_backend.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak öğrenci kayıt akışını sadeleştir, sahte yurt seçimini önlemek için konuma dayalı kilitli yurt ataması uygula, Beydağı B Blok koordinatını düzelt ve profil üzerinden admin onaylı yurt değişim talebi akışını uçtan uca kur.

### 1. Sadeleştirilmiş Kayıt ve Konuma Kilitli Yurt (`login_screen.dart`, `main.dart`)
- Kayıt ekranından **TC Kimlik No** ve **GSB Wi-Fi Şifresi** alanları ile `"TC ve GSB şifreniz yalnızca cihazınızda..."` gizlilik metnini kaldır.
- Kayıt formunda yalnızca: **GSB Wi-Fi + Malatya Konum Onayı**, **Ad Soyad**, **E-posta**, **Şifre** ve **Konumdan Otomatik Belirlenen Yurt** (kullanıcı tarafından değiştirilemez) yer alsın.
- `lib/main.dart` içindeki kayıt sonrası zorunlu `ProfileSetupScreen` yönlendirmesini kaldır; öğrenci doğrudan `StudentShell` ile başlasın. Bölüm, sınıf, oda tipi ve oda no bilgileri Profilden isteğe bağlı güncellenebilsin; Profildeki **Blok** alanını kaldır.

### 2. Hassas Konum & Beydağı B Blok Koordinatı (`0014`, `MainActivity.kt`)
- **Beydağı B Blok Erkek Öğrenci Yurdu** koordinatını Kaşifler Sokak’taki gerçek konumuna (`38.340155, 38.419328`) güncelle (`0014_beydagi_b_location.sql`, `seed.sql`, `full_setup.sql`, `demo_backend.dart`).
- Uygulama açılışında gereksiz `NEARBY_WIFI_DEVICES` izin istemini kaldır; yalnızca konum izniyle `MainActivity.kt` ve konum servisi üzerinden taze (`15 sn` / `50 m`) GPS okuması al.

### 3. Yurt Değişim Talebi & Admin Onayı (`0015_dorm_change_requests.sql`, `profile_screen.dart`, `admin_shell.dart`)
- `public.dorm_change_requests` tablosunu oluştur (`user_id`, `current_dorm_id`, `requested_dorm_id`, `reason`, `status`: `pending`/`approved`/`rejected`, `reviewed_by`, `created_at`) ve RLS politikalarını tanımla.
- `ProfileScreen`: Değiştirilemez yurt bilgisinin yanına **`Talep Et`** butonu ekle; kullanıcı hedef yurdu ve gerekçesini seçip talep gönderebilsin.
- `AdminShell`: **Gelen Talepler** altında **Yurt Talepleri** bölümünü ekle; admin talebi **Onayla** (profilin yurdunu günceller) veya **Reddet** aksiyonlarıyla yönetebilsin.
````
