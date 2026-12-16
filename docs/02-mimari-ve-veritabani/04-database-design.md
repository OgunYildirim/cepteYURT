# 04 — Veritabanı Tasarımı (Supabase / PostgreSQL)

Veritabanı katmanı **39 ilişkisel tablo**, **13 ENUM tipi**, **7 güvenlik tanımlı görünüm**, **tetikleyiciler**, **atomik RPC fonksiyonları**, **3 Storage kovası**, **Realtime yayını** ve **2 `pg_cron` görevi** içerir. Kaynak dosyalar:

- [`supabase/migrations/0001_schema.sql`](../../supabase/migrations/0001_schema.sql)
- [`supabase/migrations/0002_logic.sql`](../../supabase/migrations/0002_logic.sql)
- [`supabase/migrations/0003_rls_storage.sql`](../../supabase/migrations/0003_rls_storage.sql)
- [`supabase/seed.sql`](../../supabase/seed.sql)

---

## 1. İlişki Diyagramı (ER — Ana Varlıklar)

```mermaid
erDiagram
  dormitories ||--o{ dorm_blocks : "has"
  dormitories ||--o{ profiles : "houses"
  dormitories ||--o{ announcements : "publishes"
  dormitories ||--o{ meals : "serves"
  dormitories ||--o{ tickets : "receives"
  dormitories ||--o{ laundry_machines : "owns"
  dormitories ||--o{ swap_listings : "from"
  dormitories ||--o{ community_posts : "scopes"

  profiles ||--o{ tickets : "creates"
  tickets ||--o{ ticket_events : "tracks"
  meals ||--o{ meal_ratings : "rated_by"
  meals ||--o{ meal_attendance : "attended_by"
  meal_requests ||--o{ meal_request_supports : "supported_by"
  laundry_machines ||--o{ laundry_sessions : "locked_by"

  swap_listings ||--o{ swap_matches : "cross_matches"
  swap_listings ||--o{ swap_requests : "receives"
  community_posts ||--o{ post_responses : "receives"
  conversations ||--o{ conversation_members : "includes"
  conversations ||--o{ messages : "contains"
  places ||--o{ place_votes : "voted_by"
  profiles ||--o{ leave_entries : "logs"
  profiles ||--o{ personal_notes : "writes"
  profiles ||--o{ notifications : "receives"
  profiles ||--o{ reports : "submits"
```

---

## 2. ENUM Tipleri (13 Adet)

| ENUM | Değerler |
| --- | --- |
| `user_role` | `'student'`, `'staff'`, `'admin'` |
| `dorm_gender` | `'kiz'`, `'erkek'` |
| `meal_kind` | `'kahvalti'`, `'aksam'` |
| `ticket_kind` | `'ariza'`, `'sikayet'` |
| `ticket_status` | `'iletildi'`, `'inceleniyor'`, `'isleme_alindi'`, `'cozuldu'` |
| `machine_status` | `'bos'`, `'dolu'`, `'arizali'` |
| `swap_status` | `'active'`, `'matched'`, `'archived'`, `'removed'` |
| `request_status` | `'pending'`, `'accepted'`, `'rejected'`, `'cancelled'`, `'completed'` |
| `post_kind` | `'second_hand'`, `'ride'`, `'group_order'`, `'borrow'`, `'cargo'`, `'game'`, `'skill'` |
| `post_status` | `'open'`, `'closed'`, `'removed'` |
| `conversation_kind` | `'swap'`, `'cargo'`, `'post'`, `'mezat'` |
| `day_type` | `'weekday'`, `'weekend'` |
| `route_type` | `'bus'`, `'tram'`, `'ring'` |

---

## 3. Tablo Kataloğu (39 Tablo)

### A. Çekirdek, Kimlik ve Sistem (8 Tablo)

| Tablo | PK | Temel Alanlar & FK | Önemli Kısıtlar / İndeksler |
| --- | --- | --- | --- |
| `dormitories` | `id (uuid)` | `name`, `dorm_type`, `address`, `district`, `postal_code`, `lat`, `lng`, `phone`, `nearest_stop`, `laundry_machine_count`, `is_active` | `laundry_machine_count BETWEEN 0 AND 60` |
| `dorm_blocks` | `id (uuid)` | `dormitory_id → dormitories`, `name` | `UNIQUE(dormitory_id, name)` |
| `staff_invites` | `email (text)` | `username (unique)`, `role`, `dormitory_id → dormitories`, `full_name`, `created_at` | `CHECK (role IN ('staff','admin'))` |
| `gsb_network_rules` | `id (uuid)` | `dormitory_id (nullable)`, `ssid_patterns text[]`, `allowed_cidrs cidr[]`, `is_active`, `created_at` | İlk öğrenci kaydı için izinli GSB Wi-Fi SSID/IP kuralları |
| `profiles` | `id → auth.users` | `email`, `edu_email (unique)`, `is_edu_verified`, `username (unique)`, `full_name`, `department`, `class_year`, `dormitory_id`, `block_id`, `room_type`, `room_no`, `role`, `is_verified`, `is_blocked`, `registered_via_gsb`, `registered_in_malatya`, `registered_wifi_ssid`, `registered_lat`, `registered_lng`, `registered_ip`, `pinned_modules[]`, `leave_quota_days`, `curfew_reminder`, `notification_prefs` | `cardinality(pinned_modules) <= 4`, `profiles_dorm_idx` |
| `device_tokens` | `token (text)` | `user_id → profiles`, `platform`, `updated_at` | `platform IN ('android','ios','web')` |
| `app_settings` | `key (text)` | `value (jsonb)` | `laundry_max_per_user=1`, `laundry_grace_minutes=10`, `gsb_enforce_registration=true`, `gsb_allowed_ssids` |
| `notifications` | `id (uuid)` | `user_id → profiles`, `type`, `title`, `body`, `data (jsonb)`, `is_read`, `created_at` | `notifications_user_idx (user_id, created_at DESC)` |

### B. Resmi Yurt İşlemleri (14 Tablo)

| Tablo | PK | Temel Alanlar & FK | Önemli Kısıtlar / İndeksler |
| --- | --- | --- | --- |
| `announcements` | `id (uuid)` | `dormitory_id`, `title`, `body`, `category`, `image_url`, `target_block_ids[]`, `is_urgent`, `is_featured`, `created_by`, `published_at` | `target_block_ids='{}'` = tüm yurt |
| `meals` | `id (uuid)` | `dormitory_id`, `meal_date`, `kind`, `items[]`, `calories`, `note` | `UNIQUE(dormitory_id, meal_date, kind)` |
| `meal_ratings` | `(meal_id, user_id)` | `rating (1–5)`, `created_at` | Öğün başına tek oy |
| `meal_attendance` | `(meal_id, user_id)` | `ate_in_cafeteria (bool)`, `created_at` | Yemekhaneden / Dışarıdan |
| `meal_comments` | `id (uuid)` | `dormitory_id`, `meal_id (nullable)`, `meal_date`, `kind`, `user_id`, `body (2–400)`, `created_at` | RLS: `06:00–16:00` kahvaltı, `16:00–23:00` akşam (`Europe/Istanbul`), yalnızca aktif öğrenci + bugün |
| `meal_requests` | `id (uuid)` | `dormitory_id`, `user_id`, `body (3–280)`, `created_at` | `char_length(body) BETWEEN 3 AND 280` |
| `meal_request_supports` | `(request_id, user_id)` | — | Tekil `+1` destek |
| `tickets` | `id (uuid)` | `dormitory_id`, `user_id`, `kind`, `category`, `block_name`, `room_no`, `description`, `photo_urls[]`, `is_anonymous`, `status` | Anonimlik yalnızca `sikayet`; arızada `room_no` zorunlu; en fazla 3 foto |
| `ticket_events` | `id (uuid)` | `ticket_id → tickets`, `author_id`, `author_is_staff`, `status`, `message`, `created_at` | Kronolojik durum zaman çizelgesi |
| `laundry_machines` | `id (uuid)` | `dormitory_id`, `number`, `status`, `ends_at`, `updated_at` | `UNIQUE(dormitory_id, number)` |
| `laundry_sessions` | `id (uuid)` | `machine_id`, `user_id`, `started_at`, `ends_at`, `notified`, `released_at` | Gizlilik: başlatan kimlik ana tabloda değil burada tutulur |
| `canteen_items` | `id (uuid)` | `dormitory_id (nullable)`, `category`, `name`, `price`, `sort_order`, `updated_by` | `price >= 0`; `dormitory_id IS NULL` = genel liste |
| `transport_routes` | `id (uuid)` | `dormitory_id (nullable)`, `name`, `route_kind`, `direction`, `stop_name` | `bus`, `tram`, `ring` |
| `transport_departures` | `id (uuid)` | `route_id → transport_routes`, `day_kind`, `departure_time` | `transport_dep_idx` |

### C. Öğrenci Meydanı, Forum, Mezat, Sohbet, Kişisel ve Moderasyon (17 Tablo)

| Tablo | PK | Temel Alanlar & FK | Önemli Kısıtlar / İndeksler |
| --- | --- | --- | --- |
| `mezat_items` | `id (uuid)` | `user_id`, `dormitory_id (nullable)`, `listing_type ('satilik'/'kiralik')`, `category`, `title`, `description`, `price`, `rental_period`, `photo_urls[]`, `status` | Memura 0 satır RLS; `kiralik` için `rental_period` zorunlu |
| `mezat_contacts` | `item_id → mezat_items` | `owner_id`, `contact_phone`, `created_at` | Zorunlu tel no (≥10 rakam); **yalnızca sahibi & admin** okuyabilir |
| `forum_topics` | `id (uuid)` | `user_id`, `dormitory_id (nullable)`, `category`, `title (3–120)`, `body (5–1500)`, `reply_count`, `created_at`, `expires_at` | `CHECK (expires_at <= created_at + interval '3 days')`, memurlara 0 satır RLS |
| `forum_comments` | `id (uuid)` | `topic_id → forum_topics`, `parent_comment_id (nullable)`, `user_id`, `body (2–600)`, `created_at` | Süresi dolan başlığa yazılamaz; memurlara 0 satır RLS |
| `swap_listings` | `id (uuid)` | `user_id`, `from_dorm_id`, `room_type`, `target_dorm_ids[]`, `reason`, `urgency`, `status`, `expires_at` | Kullanıcı başına **1 aktif ilan** (`partial unique index`) |
| `swap_matches` | `id (uuid)` | `listing_a`, `listing_b`, `created_at` | `CHECK (listing_a < listing_b)`, `UNIQUE(listing_a, listing_b)` |
| `swap_requests` | `id (uuid)` | `listing_id`, `requester_id`, `message`, `status` | `UNIQUE(listing_id, requester_id)` |
| `community_posts` | `id (uuid)` | `user_id`, `kind`, `dormitory_id`, `block_name`, `title`, `description`, `category`, `price`, `is_free`, `photo_urls[]`, `capacity`, `joined_count`, `starts_at`, `expires_at`, `status`, `payload (jsonb)` | `photo_urls <= 3`, `community_posts_kind_idx` |
| `post_responses` | `(post_id, user_id)` | `status`, `message`, `created_at` | Katılım / onay kayıtları |
| `conversations` | `id (uuid)` | `kind`, `ref_id`, `title`, `is_group`, `created_at` | `conversations_ref_idx` |
| `conversation_members` | `(conversation_id, user_id)` | — | `conversation_members_user_idx` |
| `messages` | `id (uuid)` | `conversation_id`, `sender_id`, `body (1–2000)`, `created_at` | `messages_conv_idx` |
| `places` | `id (uuid)` | `name`, `tags[]`, `description`, `address`, `lat`, `lng`, `transport_note`, `student_discount`, `created_by` | Malatya mekan önerileri |
| `place_votes` | `(place_id, user_id)` | `rating (1–5)` | Mekan başına tek oy |
| `leave_entries` | `id (uuid)` | `user_id`, `start_date`, `end_date`, `note` | `CHECK (end_date >= start_date)` |
| `personal_notes` | `id (uuid)` | `user_id`, `body`, `created_at` | Kişisel notlar |
| `reports` | `id (uuid)` | `reporter_id`, `target_type`, `target_id`, `reason`, `status` | `target_type IN ('swap_listing','community_post','message','place','user')` |

---

## 4. Görünümler (Views — 7 Adet)

| Görünüm | Amaç | Dahili Güvenlik Filtresi |
| --- | --- | --- |
| `public_profiles` | İlan kartlarında ad, bölüm, sınıf, doğrulama rozeti | Yalnızca `student` satırları; `is_active_student() OR is_admin()` |
| `meal_stats` | Ortalama puan, oy sayısı, yemekhanede/dışarıda yiyen sayıları | `dormitory_id = my_dorm() OR is_admin()` |
| `meal_request_view` | `+1` destek sayısı, `supported_by_me`, `is_mine` | `dormitory_id = my_dorm() OR is_admin()` |
| `staff_tickets` | Memur/yönetici bilet listesi; **anonimde `room_no` ve `requester_name` `NULL`** | `is_admin() OR (is_staff() AND dormitory_id = my_dorm())` |
| `staff_ticket_events` | Memur bilet olay geçmişi | `is_admin() OR (is_staff() AND t.dormitory_id = my_dorm())` |
| `place_view` | Mekan ortalama puanı, oy sayısı ve kullanıcının kendi oyu | `is_active_student() OR is_admin()` |
| `admin_ticket_stats` | Yurt/tür/durum bazlı istatistik gruplaması | `WHERE is_admin()` |

---

## 5. RPC Fonksiyonları, Tetikleyiciler ve Otomasyon

### Tetikleyiciler
- `trg_enforce_signup_domain` (`BEFORE INSERT ON auth.users`): `.edu.tr` veya `staff_invites` yoksa kaydı reddeder.
- `trg_handle_new_user` (`AFTER INSERT ON auth.users`): Otomatik `profiles` satırı ve rol ataması.
- `trg_protect_profile_columns` (`BEFORE UPDATE ON profiles`): Yetki yükseltme ve personel yurt değişimini engeller.
- `trg_sync_laundry_machines` (`AFTER INSERT/UPDATE ON dormitories`): Yurt kapasitesine göre 1–N makineleri otomatik senkronize eder.
- `trg_announcement_created`, `trg_ticket_created`, `trg_swap_listing_created` (otomatik çapraz eşleşme), `trg_swap_request_created`, `trg_set_post_defaults` (24 sa ödünç, +1 sa oyun), `trg_check_message_sender`.

### Atomik RPC Fonksiyonları (`SECURITY DEFINER`)
- `staff_respond_ticket(p_ticket, p_status, p_message)`
- `start_laundry(p_machine, p_minutes)` (`FOR UPDATE` satır kilidi + tek makine sınırı)
- `finish_laundry(p_machine)`
- `staff_set_machine_status(p_machine, p_status)`
- `respond_swap_request(p_request, p_accept)`
- `complete_swap(p_request)`
- `join_post(p_post, p_message)`
- `respond_post(p_post, p_user, p_accept)`

### Storage, Realtime ve `pg_cron`
- **Storage Kovaları:** `ticket-photos` (private, imzalı URL, `{dorm_id}/{user_id}/{dosya}`), `announcement-images` (public read, personel write), `post-images` (public read, sahip write).
- **Realtime Tabloları:** `laundry_machines`, `messages`, `notifications`, `community_posts`, `announcements`.
- **`pg_cron` Görevleri:** `laundry_tick()` (her dakika: bildirim + otomatik boşalt), `cleanup_expired()` (15 dk’da bir: süresi dolan ilan & bildirim temizliği).

> **Canlı Geçiş Notu (`kargo teslimat kodu`):** `respond_post` onayında teslimat kodu özel sohbete gönderilir. Canlı ortamda ilave güvenlik için teslimat kodunun `community_posts.payload` alanı yerine yalnızca sahibi okuyabilen ayrı bir özel sütun/tablo ya da istemci onay diyaloğunda girilen değerin doğrudan sohbet mesajına aktarılması önerilir (`prompts/13-testing-and-verification.md` içinde kontrol listesine eklenmiştir).
