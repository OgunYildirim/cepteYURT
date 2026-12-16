# 06 — Kimlik Doğrulama, Yetkilendirme ve Güvenlik

## 1. Kimlik Doğrulama (Authentication) Akışları

### A. Öğrenci Kayıt & Giriş (`LoginScreen`)
1. Öğrenci e-postasını girer; istemci ve veritabanı (`trg_enforce_signup_domain`) adresin **`.edu.tr`** ile bittiğini doğrular.
2. Supabase Auth üzerinden 6 haneli tek kullanımlık doğrulama kodu (OTP) e-postaya gönderilir (`signInWithOtp`).
3. `verifyOTP(..., type: OtpType.email)` başarılı olduğunda `trg_handle_new_user` tetikleyicisi `public.profiles` satırını `role='student'`, `is_verified=true` olarak oluşturur.
4. `dormitory_id` veya `full_name` boşsa `AuthGate` kullanıcıyı zorunlu `ProfileSetupScreen` ekranına yönlendirir.

### B. Yurt Memuru & Sistem Yöneticisi Girişi (`StaffLoginScreen`)
1. Standart öğrenci kayıt ekranından personel hesabı oluşturulamaz.
2. Sistem yöneticisi `public.staff_invites(email, role, dormitory_id, full_name)` tablosuna kurumsal e-postayı ekler.
3. Davetli e-posta `StaffLoginScreen` üzerinden şifre (`signInWithPassword`) veya OTP ile giriş yapar.
4. İlk kayıtta `trg_handle_new_user` bu daveti yakalayıp otomatik olarak `role = 'staff'` (veya `'admin'`) ve `dormitory_id` atar.

---

## 2. Rol ve CRUD Yetki Matrisi (RBAC)

| Modül / Tablo | Öğrenci (`student`) | Yurt Memuru (`staff`) | Sistem Yöneticisi (`admin`) |
| --- | --- | --- | --- |
| `dormitories` / `dorm_blocks` | `R` (tümü) | `R` (tümü), `U` (sadece kendi yurdu iletişim) | `CRUD` (tümü) |
| `staff_invites` | Erişim yok | Erişim yok | `CRUD` |
| `profiles` | `R/U` (yalnızca kendi; rol/engel/onay kilitli) | `R/U` (yalnızca kendi; rol/yurt kilitli) | `R/U` (tüm kullanıcılar, rol & engel) |
| `announcements` | `R` (kendi yurdu & bloğu) | `CRUD` (kendi yurdu) | `CRUD` (tümü) |
| `meals` | `R` (kendi yurdu) | `CRUD` (kendi yurdu) | `CRUD` (tümü) |
| `meal_ratings` / `meal_attendance` | `C/R(/U)` (kendi oyu, öğün başına 1) | `R` (toplam `meal_stats` üzerinden) | `R` |
| `meal_requests` / `supports` | `C/R/D` (kendi yurdu, kendi talebi) | `R/D` (kendi yurdu) | `R/D` (tümü) |
| `tickets` / `ticket_events` | `C/R` (yalnızca kendi biletleri) | `R` (`staff_tickets` anonim maskeli), yanıt RPC | `R` (tümü + `admin_ticket_stats`), yanıt RPC |
| `laundry_machines` / `sessions` | `R` (kendi yurdu), `start/finish_laundry` RPC | `R` (kendi yurdu), `staff_set_machine_status` RPC | `R`, `staff_set_machine_status` RPC |
| `canteen_items` / `transport_*` | `R` (salt-okunur) | `CRUD` (kendi yurdu) | `CRUD` (tümü) |
| `swap_listings` / `matches` / `requests` | `CRUD` (kendi yurt tipi `kiz`/`erkek`) | **Erişim yok (RLS: 0 satır)** | `R/U/D` (moderasyon) |
| `community_posts` / `responses` | `CRUD` (yurt/genel kuralına göre) | **Erişim yok (RLS: 0 satır)** | `R/U/D` (moderasyon) |
| `conversations` / `messages` | `C/R` (yalnızca üye olduğu sohbet) | **Erişim yok (RLS: 0 satır)** | Erişim yok (özel mesaj gizliliği) |
| `places` / `place_votes` | `C/R/U/D` (kendi önerisi/oyu) | **Erişim yok** | `CRUD` |
| `leave_entries` / `personal_notes` | `CRUD` (yalnızca kendi) | Erişim yok | Erişim yok |
| `reports` | `C/R` (kendi bildirimi) | Erişim yok | `R/U` (tümü, moderasyon) |

---

## 3. Veritabanı Seviyesinde Zorlanan Güvenlik Kuralları

1. **Tüm 33 Tabloda RLS Aktif:** `ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY`.
2. **Yetki Yükseltme (Privilege Escalation) Koruması:** `trg_protect_profile_columns` tetikleyicisi, admin dışındaki kullanıcıların `role`, `is_blocked`, `is_verified`, `email` (ve memurların `dormitory_id`) alanlarını değiştirmesini reddeder.
3. **Cinsiyet / Yurt Tipi İzolasyonu (Becayiş):** `swap_read` ve `swap_insert` politikaları `dorm_type_of(from_dorm_id) = my_dorm_type()` ve `dorms_all_of_type(target_dorm_ids, my_dorm_type())` kontrolü yapar.
4. **Anonim Şikayet Kimlik Maskelemesi:** Memurlar `tickets` tablosunu doğrudan okuyamaz; yalnızca `staff_tickets` görünümünü okur. `is_anonymous = true` olduğunda `room_no` ve `requester_name` alanları veritabanı seviyesinde `NULL` döner.
5. **Özel Fotoğraf Erişimi:** `ticket-photos` Storage kovası `public = false` olup fotoğraflar yalnızca sahibi veya ilgili yurdun memuru tarafından `createSignedUrl(..., 3600)` ile 1 saatlik geçici bağlantı üzerinden açılır.
6. **Sohbet İzolasyonu:** `messages` ekleme/okuma işlemleri `is_conversation_member(conversation_id)` ve `NOT is_blocked` kontrolüne bağlıdır.
7. **Çamaşırhane Yarış Durumu (Race Condition) Koruması:** `start_laundry` fonksiyonu `SELECT * FROM laundry_machines ... FOR UPDATE` satır kilidi kullanarak iki öğrencinin aynı anda aynı makineyi başlatmasını engeller.
8. **Gizli Anahtar Yönetimi:** `SUPABASE_ANON_KEY` ve `SUPABASE_URL` repoda yer almaz; `service_role` anahtarı mobil istemcide **asla** kullanılmaz.
