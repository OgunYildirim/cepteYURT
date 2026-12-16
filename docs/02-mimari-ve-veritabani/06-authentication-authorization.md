# 06 — Kimlik Doğrulama, Yetkilendirme ve Güvenlik

## 1. Kimlik Doğrulama (Authentication) Akışları

### A. Öğrenci İlk Kayıt (`LoginScreen` → `İlk Kayıt` Sekmesi — v2)
1. **GSB Wi-Fi + Malatya Konum Zorunluluğu:** Öğrencinin cihazı yurt **GSB Wi-Fi** ağına (`GSBWIFI`, `GSB-WIFI`, `KYKWIFI` vb.) bağlı olmalı **ve** cihaz konumu **Malatya** sınırları içinde (`37.80 ≤ lat ≤ 39.20`, `37.15 ≤ lng ≤ 39.15`) doğrulanmalıdır. `GsbWifiService`, Android üzerinde native `MethodChannel('tr.gov.cepteyurt/wifi')` ile SSID ve koordinat bilgisini birlikte denetler.
2. **E-posta ve Şifre (`.edu.tr` Zorunlu Değil):** Öğrenci herhangi bir geçerli e-posta adresi, şifre (≥6 karakter) ve şifre tekrarı ile kayıt olabilir. Veritabanındaki `trg_enforce_signup_domain` tetikleyicisi `.edu.tr` şartı yerine `registered_via_gsb = true` ve `registered_in_malatya = true` bayraklarını kontrol eder.
3. **Tek Kullanımlık Kod (6 Haneli OTP):** Supabase Auth (`signUp`) e-posta adresine 6 haneli doğrulama kodu gönderir.
4. **Doğrulama ve İsteğe Bağlı `.edu.tr` Rozeti:** `verifyOTP(..., type: OtpType.signup)` onaylandığında `is_verified=true` açılır. Kayıt e-postası `.edu.tr` ise `is_edu_verified=true` otomatik verilir; değilse öğrenci isterse `ProfileScreen` üzerinden sonradan `.edu.tr` doğrulaması yaparak rozet alabilir.

> **Önemli Mimari Not (Client Spoof Koruması):** Yalnızca istemcide SSID kontrolü yapmak kötü niyetli kullanıcıya karşı tek başına yeterli değildir. Bu nedenle canlı ortamda ilk kayıt isteğinin bir **Supabase Edge Function** üzerinden geçirilerek istek IP adresinin `gsb_network_rules.allowed_cidrs` (yurt GSB çıkış IP blokları) listesiyle doğrulanması mimariye dahil edilmiştir. `registered_via_gsb`, `registered_wifi_ssid` ve `registered_ip` alanları istemci UPDATE’ine kapalıdır.

### B. Öğrenci Sonraki Girişler (`LoginScreen` → `Giriş Yap` Sekmesi)
1. GSB Wi-Fi ile bir kez kayıt olup doğrulanan öğrenci, **sonraki tüm girişlerinde ağ kısıtı olmadan** (mobil veri, ev Wi-Fi, kafe Wi-Fi vb.) **E-posta + Şifre** (`signInWithPassword`) ile giriş yapar.
2. *"Şifremi unuttum, e-posta koduyla giriş"* bağlantısı tek kullanımlık kurtarma kodu gönderir.

### C. Yurt Memuru & Sistem Yöneticisi Girişi (`StaffLoginScreen`)
1. **Harici ağ / GSB Wi-Fi kontrolü ve `.edu.tr` şartı yoktur.** Standart öğrenci kayıt ekranından personel hesabı oluşturulamaz.
2. Sistem yöneticisi `public.staff_invites(email, username, role, dormitory_id, full_name)` tablosunda hesabı ve kullanıcı adını tanımlar.
3. Memur ve yönetici, kendilerine atanan **kullanıcı adı (veya kurumsal e-posta) + şifre** ile doğrudan giriş yapar. Kullanıcı adı girildiğinde `resolve_staff_email(p_identifier)` RPC’si kurumsal e-postayı çözümler ve `signInWithPassword` çalıştırılır.
4. `AuthGate` giriş yapan kullanıcının rolüne göre doğrudan `StaffShell` veya `AdminShell` ekranını açar; öğrenci arayüzü hiç gösterilmez.

---

## 2. Rol ve CRUD Yetki Matrisi (RBAC)

| Modül / Tablo | Öğrenci (`student`) | Yurt Memuru (`staff`) | Sistem Yöneticisi (`admin`) |
| --- | --- | --- | --- |
| `dormitories` / `dorm_blocks` | `R` (tümü) | `R` (tümü), `U` (sadece kendi yurdu iletişim) | `CRUD` (tümü) |
| `gsb_network_rules` | `R` (sadece aktif desenler) | Erişim yok | `CRUD` |
| `staff_invites` | Erişim yok | Erişim yok | `CRUD` (`username` dahil) |
| `profiles` | `R/U` (kendi; rol/engel/onay/gsb damgası kilitli) | `R/U` (kendi; rol/yurt kilitli) | `R/U` (tüm kullanıcılar, rol & engel) |
| `announcements` | `R` (kendi yurdu & bloğu) | `CRUD` (kendi yurdu) | `CRUD` (tümü) |
| `meals` | `R` (kendi yurdu) | `CRUD` (kendi yurdu) | `CRUD` (tümü) |
| `meal_ratings` / `meal_attendance` | `C/R(/U)` (öğün başına 1) | `R` (`meal_stats` üzerinden) | `R` |
| `meal_requests` / `supports` | `C/R/D` (kendi yurdu, kendi talebi) | `R/D` (kendi yurdu) | `R/D` (tümü) |
| `tickets` / `ticket_events` | `C/R` (kendi biletleri) | `R` (`staff_tickets` anonim maskeli), yanıt RPC | `R` (tümü + `admin_ticket_stats`), yanıt RPC |
| `laundry_machines` / `sessions` | `R` (kendi yurdu), `start/finish_laundry` RPC | `R` (kendi yurdu), `staff_set_machine_status` RPC | `R`, `staff_set_machine_status` RPC |
| `canteen_items` / `transport_*` | `R` (salt-okunur) | `CRUD` (kendi yurdu) | `CRUD` (tümü) |
| `swap_listings` / `matches` / `requests` | `CRUD` (kendi yurt tipi `kiz`/`erkek`) | **Erişim yok (RLS: 0 satır)** | `R/U/D` (moderasyon) |
| `community_posts` / `responses` | `CRUD` (yurt/genel kuralına göre) | **Erişim yok (RLS: 0 satır)** | `R/U/D` (moderasyon) |
| `conversations` / `messages` | `C/R` (yalnızca üye) | **Erişim yok (RLS: 0 satır)** | Erişim yok (özel mesaj gizliliği) |
| `places` / `place_votes` | `C/R/U/D` (kendi önerisi/oyu) | **Erişim yok** | `CRUD` |
| `leave_entries` / `personal_notes` | `CRUD` (yalnızca kendi) | Erişim yok | Erişim yok |
| `reports` | `C/R` (kendi bildirimi) | Erişim yok | `R/U` (moderasyon) |

---

## 3. Veritabanı Seviyesinde Zorlanan Güvenlik Kuralları

1. **Tüm 34 Tabloda RLS Aktif:** `ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY`.
2. **Yetki Yükseltme ve Ağ Damgası Koruması:** `trg_protect_profile_columns` tetikleyicisi, admin dışındaki kullanıcıların `role`, `is_blocked`, `is_verified`, `edu_email`, `is_edu_verified`, `email`, `username`, `registered_via_gsb`, `registered_in_malatya`, `registered_wifi_ssid`, `registered_lat`, `registered_lng` ve `registered_ip` (memur için ayrıca `dormitory_id`) alanlarını değiştirmesini engeller.
3. **Yurt Tipi (Kız/Erkek) İzolasyonu:** Becayiş politikaları `dorm_type_of(from_dorm_id) = my_dorm_type()` ve `dorms_all_of_type(...)` kontrolü yapar.
4. **Anonim Şikayet Kimlik Maskelemesi:** Memurlar `staff_tickets` görünümünü okur; `is_anonymous = true` iken `room_no` ve `requester_name` `NULL` döner.
5. **Özel Fotoğraf Erişimi:** `ticket-photos` Storage kovası `public = false`, erişim yalnızca 1 saatlik `createSignedUrl` ile verilir.
6. **Sohbet İzolasyonu:** `messages` ekleme/okuma yalnızca sohbet üyelerine ve engellenmemiş hesaplara açıktır.
7. **Çamaşırhane Yarış Durumu Koruması:** `start_laundry` RPC `FOR UPDATE` satır kilidi ve `laundry_max_per_user = 1` sınırını atomik olarak zorlar.
8. **Gizli Anahtar Yönetimi:** `service_role` anahtarı mobil istemcide asla bulunmaz.
