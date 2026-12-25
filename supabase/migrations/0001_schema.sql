-- =====================================================================
-- Malatya Yurt Öğrencileri Mobil Platformu — Supabase (PostgreSQL) Şeması
-- 0001: Tipler, tablolar, indeksler
-- =====================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------
-- ENUM tipleri
-- ---------------------------------------------------------------------
create type user_role         as enum ('student', 'staff', 'admin');
create type dorm_gender       as enum ('kiz', 'erkek');
create type meal_kind         as enum ('kahvalti', 'aksam');
create type ticket_kind       as enum ('ariza', 'sikayet');
create type ticket_status     as enum ('iletildi', 'inceleniyor', 'isleme_alindi', 'cozuldu');
create type machine_status    as enum ('bos', 'dolu', 'arizali');
create type swap_status       as enum ('active', 'matched', 'archived', 'removed');
create type request_status    as enum ('pending', 'accepted', 'rejected', 'cancelled', 'completed');
create type post_kind         as enum ('second_hand', 'ride', 'group_order', 'borrow', 'cargo', 'game', 'skill');
create type post_status       as enum ('open', 'closed', 'removed');
create type conversation_kind as enum ('swap', 'cargo', 'post', 'mezat');
create type day_type          as enum ('weekday', 'weekend');
create type route_type        as enum ('bus', 'tram', 'ring');

-- ---------------------------------------------------------------------
-- Yurtlar ve bloklar
-- ---------------------------------------------------------------------
create table public.dormitories (
  id                     uuid primary key default gen_random_uuid(),
  name                   text not null,
  dorm_type              dorm_gender not null,
  address                text not null,
  district               text not null default 'Malatya',
  postal_code            text,
  lat                    double precision,
  lng                    double precision,
  phone                  text,
  nearest_stop           text,
  laundry_machine_count  smallint not null default 17 check (laundry_machine_count between 0 and 60),
  is_active              boolean not null default true,
  created_at             timestamptz not null default now()
);

create table public.dorm_blocks (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid not null references public.dormitories(id) on delete cascade,
  name          text not null,
  unique (dormitory_id, name)
);

-- Personel / yönetici davetleri: yalnızca bu tabloda olan hesaplar .edu.tr
-- veya GSB Wi-Fi şartı olmadan atanmış kullanıcı adı / e-posta + şifre ile giriş yapabilir.
create table public.staff_invites (
  email         text primary key,
  username      text unique check (username is null or length(trim(username)) >= 3),
  role          user_role not null default 'staff' check (role in ('staff', 'admin')),
  dormitory_id  uuid references public.dormitories(id) on delete set null,
  full_name     text,
  created_at    timestamptz not null default now()
);

-- GSB Wi-Fi ağ kuralları (ilk öğrenci kaydında izinli SSID ve canlı IP/CIDR listesi)
create table public.gsb_network_rules (
  id             uuid primary key default gen_random_uuid(),
  dormitory_id   uuid references public.dormitories(id) on delete cascade,
  ssid_patterns  text[] not null default '{}',
  allowed_cidrs  cidr[] not null default '{}',
  is_active      boolean not null default true,
  created_at     timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Profiller (auth.users ile 1-1)
-- ---------------------------------------------------------------------
create table public.profiles (
  id                    uuid primary key references auth.users(id) on delete cascade,
  email                 text not null,
  username              text unique check (username is null or length(trim(username)) >= 3),
  full_name             text,
  department            text,
  class_year            smallint check (class_year between 0 and 8),
  dormitory_id          uuid references public.dormitories(id),
  block_id              uuid references public.dorm_blocks(id),
  room_type             text check (room_type in ('tek', 'cift', 'uc', 'dort', 'diger')),
  room_no               text,
  role                  user_role not null default 'student',
  is_verified           boolean not null default false,
  edu_email             text unique check (edu_email is null or lower(edu_email) like '%.edu.tr'),
  is_edu_verified       boolean not null default false,
  is_blocked            boolean not null default false,
  registered_via_gsb    boolean not null default false,
  registered_in_malatya boolean not null default false,
  registered_wifi_ssid  text,
  registered_lat        double precision,
  registered_lng        double precision,
  registered_ip         text,
  avatar_url            text,
  pinned_modules        text[] not null default '{}' check (cardinality(pinned_modules) <= 4),
  leave_quota_days      smallint not null default 30,
  curfew_reminder       time,
  notification_prefs    jsonb not null default
    '{"announcements": true, "tickets": true, "swaps": true, "meal_reminder": true}'::jsonb,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);
create index profiles_dorm_idx on public.profiles (dormitory_id, role);

create table public.device_tokens (
  token       text primary key,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  platform    text not null check (platform in ('android', 'ios', 'web')),
  updated_at  timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);

create table public.app_settings (
  key    text primary key,
  value  jsonb not null
);

create table public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  type        text not null,
  title       text not null,
  body        text,
  data        jsonb not null default '{}'::jsonb,
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------------
-- Resmi duyurular
-- ---------------------------------------------------------------------
create table public.announcements (
  id               uuid primary key default gen_random_uuid(),
  dormitory_id     uuid not null references public.dormitories(id) on delete cascade,
  title            text not null,
  body             text not null,
  category         text not null default 'Genel',
  image_url        text,
  target_block_ids uuid[] not null default '{}',     -- boş = tüm yurt
  is_urgent        boolean not null default false,
  is_featured      boolean not null default false,
  created_by       uuid default auth.uid() references public.profiles(id) on delete set null,
  published_at     timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index announcements_dorm_idx on public.announcements (dormitory_id, published_at desc);

-- ---------------------------------------------------------------------
-- Yemek menüsü, puanlama, katılım ve talepler
-- ---------------------------------------------------------------------
create table public.meals (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid not null references public.dormitories(id) on delete cascade,
  meal_date     date not null,
  kind          meal_kind not null,
  items         text[] not null default '{}',
  calories      integer,
  note          text,
  created_at    timestamptz not null default now(),
  unique (dormitory_id, meal_date, kind)
);

create table public.meal_ratings (
  meal_id     uuid not null references public.meals(id) on delete cascade,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  rating      smallint not null check (rating between 1 and 5),
  created_at  timestamptz not null default now(),
  primary key (meal_id, user_id)               -- öğün başına tek oy
);

create table public.meal_attendance (
  meal_id            uuid not null references public.meals(id) on delete cascade,
  user_id            uuid not null references public.profiles(id) on delete cascade,
  ate_in_cafeteria   boolean not null,
  created_at         timestamptz not null default now(),
  primary key (meal_id, user_id)
);

create table public.meal_requests (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid not null references public.dormitories(id) on delete cascade,
  user_id       uuid not null references public.profiles(id) on delete cascade,
  body          text not null check (char_length(body) between 3 and 280),
  created_at    timestamptz not null default now()
);

create table public.meal_request_supports (
  request_id  uuid not null references public.meal_requests(id) on delete cascade,
  user_id     uuid not null references public.profiles(id) on delete cascade,
  primary key (request_id, user_id)
);

-- Günlük yemekhane yorumları (sabah 06:00–16:00 kahvaltı, 16:00–23:00 akşam yemeği)
create table public.meal_comments (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid not null references public.dormitories(id) on delete cascade,
  meal_id       uuid references public.meals(id) on delete set null,
  meal_date     date not null default ((now() at time zone 'Europe/Istanbul')::date),
  kind          meal_kind not null,
  user_id       uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body          text not null check (char_length(trim(body)) between 2 and 400),
  created_at    timestamptz not null default now()
);
create index meal_comments_window_idx on public.meal_comments (dormitory_id, meal_date, kind, created_at desc);

-- ---------------------------------------------------------------------
-- Arıza & şikayet biletleri
-- ---------------------------------------------------------------------
create table public.tickets (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid not null references public.dormitories(id),
  user_id       uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  kind          ticket_kind not null,
  category      text not null,
  block_name    text,
  room_no       text,
  description   text not null check (char_length(description) >= 5),
  photo_urls    text[] not null default '{}' check (cardinality(photo_urls) <= 3),
  is_anonymous  boolean not null default false,
  status        ticket_status not null default 'iletildi',
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  -- anonimlik yalnızca şikayet/öneri için; arızada oda bilgisi zorunlu
  constraint ticket_anon_only_complaint check (not is_anonymous or kind = 'sikayet'),
  constraint ticket_fault_needs_room check (kind <> 'ariza' or coalesce(room_no, '') <> '')
);
create index tickets_user_idx on public.tickets (user_id, created_at desc);
create index tickets_dorm_idx on public.tickets (dormitory_id, status, created_at desc);

create table public.ticket_events (
  id              uuid primary key default gen_random_uuid(),
  ticket_id       uuid not null references public.tickets(id) on delete cascade,
  author_id       uuid references public.profiles(id) on delete set null,
  author_is_staff boolean not null default false,
  status          ticket_status not null,
  message         text,
  created_at      timestamptz not null default now()
);
create index ticket_events_ticket_idx on public.ticket_events (ticket_id, created_at);

-- ---------------------------------------------------------------------
-- Çamaşırhane
-- ---------------------------------------------------------------------
create table public.laundry_machines (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid not null references public.dormitories(id) on delete cascade,
  number        smallint not null,
  status        machine_status not null default 'bos',
  ends_at       timestamptz,
  updated_at    timestamptz not null default now(),
  unique (dormitory_id, number)
);

-- Kim başlattı bilgisi herkese açık tabloda tutulmaz (gizlilik).
create table public.laundry_sessions (
  id           uuid primary key default gen_random_uuid(),
  machine_id   uuid not null references public.laundry_machines(id) on delete cascade,
  user_id      uuid not null references public.profiles(id) on delete cascade,
  started_at   timestamptz not null default now(),
  ends_at      timestamptz not null,
  notified     boolean not null default false,
  released_at  timestamptz
);
create index laundry_sessions_user_idx on public.laundry_sessions (user_id, ends_at);

-- ---------------------------------------------------------------------
-- Kantin fiyat listesi & ulaşım
-- ---------------------------------------------------------------------
create table public.canteen_items (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid references public.dormitories(id) on delete cascade,  -- null = tüm yurtlar
  category      text not null,
  name          text not null,
  price         numeric(8, 2) not null check (price >= 0),
  sort_order    integer not null default 0,
  updated_by    uuid default auth.uid() references public.profiles(id) on delete set null,
  updated_at    timestamptz not null default now()
);

create table public.transport_routes (
  id            uuid primary key default gen_random_uuid(),
  dormitory_id  uuid references public.dormitories(id) on delete cascade,
  name          text not null,
  route_kind    route_type not null,
  direction     text,
  stop_name     text
);

create table public.transport_departures (
  id              uuid primary key default gen_random_uuid(),
  route_id        uuid not null references public.transport_routes(id) on delete cascade,
  day_kind        day_type not null,
  departure_time  time not null
);
create index transport_dep_idx on public.transport_departures (route_id, day_kind, departure_time);

-- ---------------------------------------------------------------------
-- Becayiş (yurtlar arası nakil)
-- ---------------------------------------------------------------------
create table public.swap_listings (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  from_dorm_id    uuid not null references public.dormitories(id),
  room_type       text,
  target_dorm_ids uuid[] not null check (cardinality(target_dorm_ids) >= 1),
  reason          text,
  urgency         text not null default 'normal' check (urgency in ('normal', 'acil')),
  status          swap_status not null default 'active',
  expires_at      timestamptz not null default (now() + interval '30 days'),
  created_at      timestamptz not null default now()
);
-- Kullanıcı başına tek aktif ilan
create unique index swap_one_active_per_user on public.swap_listings (user_id) where status = 'active';
create index swap_listings_from_idx on public.swap_listings (from_dorm_id) where status = 'active';

create table public.swap_matches (
  id         uuid primary key default gen_random_uuid(),
  listing_a  uuid not null references public.swap_listings(id) on delete cascade,
  listing_b  uuid not null references public.swap_listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  check (listing_a < listing_b),
  unique (listing_a, listing_b)
);

create table public.swap_requests (
  id          uuid primary key default gen_random_uuid(),
  listing_id  uuid not null references public.swap_listings(id) on delete cascade,
  requester_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  message     text,
  status      request_status not null default 'pending',
  created_at  timestamptz not null default now(),
  unique (listing_id, requester_id)
);

-- ---------------------------------------------------------------------
-- Topluluk ilanları (ikinci el, yol arkadaşı, ortak sipariş, ödünç,
-- kargo, oyun/spor, yetenek/destek) — tek tabloda `kind` ile ayrılır
-- ---------------------------------------------------------------------
create table public.community_posts (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  kind          post_kind not null,
  dormitory_id  uuid not null references public.dormitories(id),
  block_name    text,
  title         text not null check (char_length(title) between 3 and 120),
  description   text,
  category      text,
  price         numeric(10, 2) check (price is null or price >= 0),
  is_free       boolean not null default false,
  photo_urls    text[] not null default '{}' check (cardinality(photo_urls) <= 3),
  capacity      integer check (capacity is null or capacity > 0),
  joined_count  integer not null default 0,
  starts_at     timestamptz,
  expires_at    timestamptz,
  status        post_status not null default 'open',
  payload       jsonb not null default '{}'::jsonb,   -- türe özel alanlar (kargo firması, güzergah vb.)
  created_at    timestamptz not null default now()
);
create index community_posts_kind_idx on public.community_posts (kind, status, created_at desc);
create index community_posts_dorm_idx on public.community_posts (dormitory_id, kind, status);

create table public.post_responses (
  post_id     uuid not null references public.community_posts(id) on delete cascade,
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  status      request_status not null default 'pending',
  message     text,
  created_at  timestamptz not null default now(),
  primary key (post_id, user_id)
);

-- ---------------------------------------------------------------------
-- Uygulama içi sohbet (becayiş, kargo teslim kodu, ilan görüşmeleri)
-- ---------------------------------------------------------------------
create table public.conversations (
  id          uuid primary key default gen_random_uuid(),
  kind        conversation_kind not null,
  ref_id      uuid,
  title       text,
  is_group    boolean not null default false,
  created_at  timestamptz not null default now()
);
create index conversations_ref_idx on public.conversations (kind, ref_id);

create table public.conversation_members (
  conversation_id  uuid not null references public.conversations(id) on delete cascade,
  user_id          uuid not null references public.profiles(id) on delete cascade,
  primary key (conversation_id, user_id)
);
create index conversation_members_user_idx on public.conversation_members (user_id);

create table public.messages (
  id               uuid primary key default gen_random_uuid(),
  conversation_id  uuid not null references public.conversations(id) on delete cascade,
  sender_id        uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body             text not null check (char_length(body) between 1 and 2000),
  created_at       timestamptz not null default now()
);
create index messages_conv_idx on public.messages (conversation_id, created_at);

-- ---------------------------------------------------------------------
-- Malatya mekan önerileri
-- ---------------------------------------------------------------------
create table public.places (
  id                uuid primary key default gen_random_uuid(),
  name              text not null,
  tags              text[] not null default '{}',   -- sessiz_ders, uygun_yemek, gece_acik, sosyal
  description       text,
  address           text,
  lat               double precision,
  lng               double precision,
  transport_note    text,
  student_discount  boolean not null default false,
  created_by        uuid default auth.uid() references public.profiles(id) on delete set null,
  created_at        timestamptz not null default now()
);

create table public.place_votes (
  place_id  uuid not null references public.places(id) on delete cascade,
  user_id   uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  rating    smallint not null check (rating between 1 and 5),
  primary key (place_id, user_id)
);

-- ---------------------------------------------------------------------
-- Kişisel araçlar: izin sayacı ve notlar
-- ---------------------------------------------------------------------
create table public.leave_entries (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  start_date  date not null,
  end_date    date not null,
  note        text,
  created_at  timestamptz not null default now(),
  check (end_date >= start_date)
);
create index leave_entries_user_idx on public.leave_entries (user_id, start_date desc);

create table public.personal_notes (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body        text not null,
  created_at  timestamptz not null default now()
);

-- Öğrenciler arası toplu forum (doğrulama kısıtı olmadan tüm öğrencilere açık, maks. 3 gün ömürlü)
create table public.forum_topics (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  dormitory_id  uuid references public.dormitories(id) on delete set null,
  category      text not null default 'Genel',
  title         text not null check (char_length(trim(title)) between 3 and 120),
  body          text not null check (char_length(trim(body)) between 5 and 1500),
  is_anonymous  boolean not null default false,
  reply_count   integer not null default 0 check (reply_count >= 0),
  created_at    timestamptz not null default now(),
  expires_at    timestamptz not null default (now() + interval '3 days'),
  check (expires_at > created_at and expires_at <= created_at + interval '3 days')
);
create index forum_topics_active_idx on public.forum_topics (expires_at desc, created_at desc);

create table public.forum_comments (
  id                 uuid primary key default gen_random_uuid(),
  topic_id           uuid not null references public.forum_topics(id) on delete cascade,
  parent_comment_id  uuid references public.forum_comments(id) on delete cascade,
  user_id            uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body               text not null check (char_length(trim(body)) between 2 and 600),
  is_anonymous       boolean not null default false,
  created_at         timestamptz not null default now()
);
create index forum_comments_topic_idx on public.forum_comments (topic_id, created_at asc);

-- Öğrenciler arası Mezat (satılık / kiralık eşya; telefon gizli tutulur)
create table public.mezat_items (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  dormitory_id   uuid references public.dormitories(id) on delete set null,
  listing_type   text not null check (listing_type in ('satilik', 'kiralik')),
  category       text not null default 'Diğer',
  title          text not null check (char_length(trim(title)) between 3 and 120),
  description    text not null check (char_length(trim(description)) between 5 and 1200),
  price          numeric(10, 2) not null check (price >= 0),
  rental_period  text check (rental_period is null or rental_period in ('gunluk', 'haftalik', 'aylik')),
  photo_urls     text[] not null default '{}' check (cardinality(photo_urls) <= 3),
  status         text not null default 'active' check (status in ('active', 'sold', 'removed')),
  created_at     timestamptz not null default now(),
  check (listing_type <> 'kiralik' or rental_period is not null)
);
create index mezat_items_active_idx on public.mezat_items (status, listing_type, created_at desc);

-- Telefon numarası ilan açarken zorunludur ancak gizlilik gereği ayrı özel tabloda tutulur.
-- Yalnızca ilan sahibi ve sistem yöneticisi okuyabilir; öğrenciler mesajlaşma üzerinden iletişim kurar.
create table public.mezat_contacts (
  item_id        uuid primary key references public.mezat_items(id) on delete cascade,
  owner_id       uuid not null references public.profiles(id) on delete cascade,
  contact_phone  text not null check (char_length(regexp_replace(contact_phone, '[^0-9]', '', 'g')) >= 10),
  created_at     timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Moderasyon
-- ---------------------------------------------------------------------
create table public.reports (
  id           uuid primary key default gen_random_uuid(),
  reporter_id  uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  target_type  text not null check (target_type in ('swap_listing', 'community_post', 'forum_topic', 'forum_comment', 'mezat_item', 'message', 'place', 'user')),
  target_id    uuid not null,
  reason       text not null,
  status       text not null default 'open' check (status in ('open', 'resolved', 'dismissed')),
  created_at   timestamptz not null default now()
);

insert into public.app_settings (key, value) values
  ('laundry_max_per_user', '1'::jsonb),
  ('laundry_grace_minutes', '10'::jsonb),
  ('gsb_enforce_registration', 'true'::jsonb),
  ('gsb_allowed_ssids', '["GSBWIFI","GSB-WIFI","GSB_WIFI","GSB","KYKWIFI","KYK-WIFI","KYK_WIFI"]'::jsonb);
