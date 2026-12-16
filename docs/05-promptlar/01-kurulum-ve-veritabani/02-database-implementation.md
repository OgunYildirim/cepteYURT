# Prompt 02 — Supabase (PostgreSQL) Veritabanı, İş Mantığı ve RLS Kurulumu

- **Sıra:** 2 / 13
- **Bağımlılık:** `00-master-context.md`
- **Hedef Dosyalar:** `supabase/migrations/0001_schema.sql`, `0002_logic.sql`, `0003_rls_storage.sql`, `supabase/seed.sql`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` gereksinimlerine göre **cepteYURT** projesinin tüm Supabase/PostgreSQL veritabanı şemasını, tetikleyicilerini, RPC fonksiyonlarını, görünümlerini, RLS politikalarını, Storage kovalarını, Realtime yayınlarını ve `pg_cron` görevlerini 4 ayrı SQL dosyası olarak üret.

### 1. `0001_schema.sql` — 13 ENUM ve 34 Tablo
- **ENUM tipleri:** `user_role`, `dorm_gender`, `meal_kind`, `ticket_kind`, `ticket_status`, `machine_status`, `swap_status`, `request_status`, `post_kind`, `post_status`, `conversation_kind`, `day_type`, `route_type`.
- **Çekirdek tablolar (8 tablo):** `dormitories` (`laundry_machine_count 0..60`), `dorm_blocks` (UNIQUE dorm+name), `staff_invites` (PK email, `username unique`, role IN staff/admin), `gsb_network_rules` (`dormitory_id` nullable, `ssid_patterns text[]`, `allowed_cidrs cidr[]`, `is_active`), `profiles` (PK→auth.users, `username unique`, `registered_via_gsb`, `registered_wifi_ssid`, `registered_ip`, `cardinality(pinned_modules)<=4`, `leave_quota_days=30`, `curfew_reminder time`, `notification_prefs jsonb`), `device_tokens`, `app_settings` (`laundry_max_per_user=1`, `laundry_grace_minutes=10`, `gsb_enforce_registration=true`, `gsb_allowed_ssids`), `notifications`.
- **Resmi modül tabloları:** `announcements` (`target_block_ids uuid[]`), `meals` (UNIQUE dorm+date+kind), `meal_ratings` (PK meal_id+user_id, rating 1..5), `meal_attendance` (PK meal_id+user_id), `meal_requests` (body 3..280), `meal_request_supports`, `tickets` (CHECK: `not is_anonymous or kind='sikayet'`, CHECK: `kind<>'ariza' or coalesce(room_no,'')<>''`, foto ≤ 3), `ticket_events`, `laundry_machines` (UNIQUE dorm+number), `laundry_sessions` (gizlilik için başlatan kullanıcı burada tutulur), `canteen_items`, `transport_routes`, `transport_departures`.
- **Öğrenci Meydanı & kişisel tablolar:** `swap_listings` (partial unique index: kullanıcı başına 1 aktif ilan), `swap_matches` (CHECK listing_a < listing_b), `swap_requests`, `community_posts` (`payload jsonb`, foto ≤ 3), `post_responses`, `conversations`, `conversation_members`, `messages`, `places`, `place_votes`, `leave_entries` (CHECK end>=start), `personal_notes`, `reports`.
- Tüm kritik sorgular için `btree` / partial indeksler ekle.

### 2. `0002_logic.sql` — Yardımcı Fonksiyonlar, Tetikleyiciler, RPC ve Görünümler
- **Yardımcılar (`STABLE SECURITY DEFINER SET search_path = public`):** `is_admin()`, `is_staff()`, `is_active_student()`, `my_dorm()`, `my_block()`, `dorm_type_of(uuid)`, `my_dorm_type()`, `dorms_all_of_type(uuid[], dorm_gender)`, `is_conversation_member(uuid)`, `require_student()`, `require_staff_of(uuid)`, `resolve_staff_email(p_identifier text)` (personel/admin `username` → e-posta çözümleme; `anon, authenticated` için `GRANT`, canlıda hız sınırlı Edge Function notu), `notify(...)` (yalnızca sunucu tarafı, `authenticated` yetkisini `REVOKE` et).
- **Tetikleyiciler:**
  - `enforce_signup_domain` (`BEFORE INSERT ON auth.users`): `.edu.tr` ile bitmiyorsa ve `staff_invites` içinde yoksa exception fırlat; öğrenci ilk kaydında `gsb_enforce_registration` açıksa `registered_via_gsb=true` bilgisini denetle (canlıda Edge Function CIDR doğrulaması notuyla).
  - `handle_new_user` (`AFTER INSERT ON auth.users`): `staff_invites` eşleşirse ilgili rol, `dormitory_id` ve `username` ile (`is_verified=true`), yoksa `student` olarak `registered_via_gsb`, `registered_wifi_ssid`, `registered_ip` alanlarıyla `profiles` oluştur (`is_verified = (new.email_confirmed_at is not null)`).
  - `sync_email_verified` (`AFTER UPDATE OF email_confirmed_at ON auth.users`): e-posta OTP onaylandığında `profiles.is_verified = true` yap.
  - `protect_profile_columns` (`BEFORE UPDATE ON profiles`): admin olmayan kullanıcı `role`, `is_blocked`, `is_verified`, `email`, `username`, `registered_via_gsb`, `registered_wifi_ssid`, `registered_ip` (ve memur `dormitory_id`) değiştiremez.
  - `sync_laundry_machines`: yurt makine sayısına göre 1–N kayıtları otomatik üret/sil.
  - `on_announcement_created`: hedef bloktaki öğrencilere bildirim gönder.
  - `on_ticket_created`: ilk `iletildi` olayını ekle ve ilgili yurdun memurlarına bildirim gönder.
  - `on_swap_listing_created`: karşı yönlü aktif ilanları bulup `swap_matches` ekle ve iki tarafa `"Birebir becayiş eşleşmesi bulundu!"` bildirimi gönder.
  - `set_post_defaults`: `borrow` için +24 sa, `game` için `starts_at + 1 sa`, `cargo` için +7 gün, `ride` için +2 sa otomatik `expires_at` ata.
  - `check_message_sender`: üye değilse veya `is_blocked=true` ise mesajı reddet.
- **RPC Fonksiyonları:**
  - `staff_respond_ticket(p_ticket, p_status, p_message)`
  - `start_laundry(p_machine, p_minutes)` (`FOR UPDATE` kilidi, `10..240 dk`, `laundry_max_per_user` kontrolü)
  - `finish_laundry(p_machine)`
  - `staff_set_machine_status(p_machine, p_status)` (yalnızca `bos` / `arizali`)
  - `laundry_tick()` (her dk: bitenlere bildirim + grace süresi dolanları boşalt; istemciye `REVOKE`)
  - `ensure_pair_conversation` & `ensure_group_conversation` (istemciye `REVOKE`)
  - `respond_swap_request(p_request, p_accept)` & `complete_swap(p_request)`
  - `join_post(p_post, p_message)` & `respond_post(p_post, p_user, p_accept)`
  - `cleanup_expired()` (istemciye `REVOKE`)
- **Görünümler (7 adet):** `public_profiles`, `meal_stats`, `meal_request_view`, `staff_tickets` (**anonimde `room_no` ve `requester_name` NULL**), `staff_ticket_events`, `place_view`, `admin_ticket_stats`.

### 3. `0003_rls_storage.sql` — Güvenlik, Storage, Realtime ve `pg_cron`
- `DO` bloğuyla `public` şemasındaki **tüm tablolarda** `ENABLE ROW LEVEL SECURITY`.
- Memurlar (`is_staff()`) için sosyal tablolara (`swap_listings`, `community_posts`, `conversations`, `messages`, `places`) erişim **0 satır** olacak şekilde politika yaz.
- Becayiş politikalarında `dorm_type_of(from_dorm_id) = my_dorm_type()` ve `dorms_all_of_type(...)` zorla.
- `ticket-photos` (private, yol: `{dorm}/{user}/{file}`), `announcement-images` (public read, staff write), `post-images` (public read, owner write) bucket ve `storage.objects` politikaları.
- `supabase_realtime` yayınına `laundry_machines`, `messages`, `notifications`, `community_posts`, `announcements` ekle.
- `pg_cron` mevcutsa `laundry_tick` (`* * * * *`) ve `cleanup_expired` (`*/15 * * * *`) görevlerini zamanla.

### 4. `supabase/seed.sql`
`00-master-context.md` içindeki 7 Malatya yurdunu (3 kız, 4 erkek), her yurt için A/B/C bloklarını, kantin başlangıç fiyatlarını, 3 ulaşım hattını (Kampüs Ring, Trambüs, 17B) ve 3 Malatya mekan önerisini `ON CONFLICT` güvenli olarak ekle.
````
