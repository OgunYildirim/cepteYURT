# Modül: Kimlik Doğrulama ve Profil (`auth-and-profile`)

- **Amaç:** Dışarıdan yetkisiz girişleri önleyerek yalnızca `.edu.tr` doğrulamalı öğrencilerin ve `staff_invites` ile yetkilendirilmiş personelin sisteme girmesini sağlamak; kullanıcı profilini ve rol yönlendirmesini yönetmek.
- **İlgili Dosyalar:** `lib/main.dart`, `lib/features/auth/login_screen.dart`, `lib/features/auth/staff_login_screen.dart`, `lib/features/auth/profile_setup_screen.dart`, `lib/features/profile/profile_screen.dart`.
- **Veri Modelleri:** `UserRole`, `Profile`, `PublicProfile`, `StaffInvite`.
- **Veritabanı Nesneleri:** `auth.users`, `public.profiles`, `public.staff_invites`, `public.dormitories`, `public.dorm_blocks`, `trg_enforce_signup_domain`, `trg_handle_new_user`, `trg_protect_profile_columns`, `public_profiles` görünümü.
- **İş Kuralları:**
  1. Öğrenci kayıt/giriş ekranı (`LoginScreen`) yalnızca `.edu.tr` kabul eder ve 6 haneli OTP gönderir.
  2. Personel/Yönetici girişi (`StaffLoginScreen`) ayrı ekrandır; kayıt seçeneği yoktur; şifre veya OTP destekler.
  3. `AuthGate`, `profiles.role` değerine göre `StudentShell` / `StaffShell` / `AdminShell` seçer; `student` ve (`dormitory_id == null || full_name` boş) ise zorunlu `ProfileSetupScreen` açılır.
  4. Kullanıcı `role`, `is_verified`, `is_blocked`, `email` (ve memur `dormitory_id`) alanlarını güncelleyemez.
  5. `ProfileScreen`, Dijital Öğrenci Kartı, son 3 talep, hareketlerim kısayolları, koyu tema geçişi ve 4 bildirim tercih anahtarı sunar.
- **Test Senaryoları:** `.edu.tr` dışı e-posta reddedilmeli; `Personel / Yönetici Girişi` ayrı ekranı açmalı; profil kurulumunda yurt değiştiğinde seçili blok sıfırlanmalı; rol yükseltme isteği veritabanında sessizce engellenmeli.
