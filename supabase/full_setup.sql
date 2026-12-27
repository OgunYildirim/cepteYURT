-- cepteYURT — Tek Parca Canli Supabase Kurulum SQL'i
-- Sirasiyla: 0001_schema -> 0002_logic -> 0003_rls_storage -> seed -> december_2026_meals

-- >>> DOSYA: 0001_schema.sql <<<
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


-- >>> DOSYA: 0002_logic.sql <<<
-- =====================================================================
-- 0002: Yardımcı fonksiyonlar, tetikleyiciler, RPC'ler ve görünümler
-- =====================================================================

-- ---------------------------------------------------------------------
-- Yardımcı fonksiyonlar (RLS politikalarında kullanılır)
-- ---------------------------------------------------------------------
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'admin' and not is_blocked from profiles where id = auth.uid()), false)
$$;

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'staff' and not is_blocked from profiles where id = auth.uid()), false)
$$;

create or replace function public.is_active_student() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'student' and not is_blocked and dormitory_id is not null
                   from profiles where id = auth.uid()), false)
$$;

create or replace function public.my_dorm() returns uuid
language sql stable security definer set search_path = public as $$
  select dormitory_id from profiles where id = auth.uid()
$$;

create or replace function public.my_block() returns uuid
language sql stable security definer set search_path = public as $$
  select block_id from profiles where id = auth.uid()
$$;

create or replace function public.dorm_type_of(p_dorm uuid) returns dorm_gender
language sql stable security definer set search_path = public as $$
  select dorm_type from dormitories where id = p_dorm
$$;

create or replace function public.my_dorm_type() returns dorm_gender
language sql stable security definer set search_path = public as $$
  select dorm_type_of(my_dorm())
$$;

create or replace function public.dorms_all_of_type(p_dorms uuid[], p_type dorm_gender) returns boolean
language sql stable security definer set search_path = public as $$
  select cardinality(p_dorms) > 0 and not exists (
    select 1 from unnest(p_dorms) d where dorm_type_of(d) is distinct from p_type)
$$;

create or replace function public.is_conversation_member(p_conv uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from conversation_members where conversation_id = p_conv and user_id = auth.uid())
$$;

-- Doğrulanmış, engellenmemiş, yurdu seçilmiş öğrenci değilse hata fırlatır.
create or replace function public.require_student() returns uuid
language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null or not exists (
    select 1 from profiles
    where id = uid and role = 'student' and not is_blocked and dormitory_id is not null) then
    raise exception 'Bu işlem için doğrulanmış bir öğrenci hesabı gerekir.';
  end if;
  return uid;
end $$;

create or replace function public.require_staff_of(p_dorm uuid) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null or not (
       is_admin()
    or (is_staff() and my_dorm() = p_dorm)) then
    raise exception 'Bu işlem için yetkiniz yok.';
  end if;
  return uid;
end $$;

-- ---------------------------------------------------------------------
-- Bildirim üretimi (yalnızca sunucu tarafı; istemciye kapalı)
-- ---------------------------------------------------------------------
create or replace function public.notify(
  p_user uuid, p_type text, p_title text, p_body text default null, p_data jsonb default '{}'::jsonb)
returns void language plpgsql security definer set search_path = public as $$
declare pref text; enabled boolean;
begin
  pref := case p_type
    when 'announcement' then 'announcements'
    when 'ticket'       then 'tickets'
    when 'swap'         then 'swaps'
    when 'meal'         then 'meal_reminder'
    else null end;
  if pref is not null then
    select coalesce((notification_prefs ->> pref)::boolean, true) into enabled
    from profiles where id = p_user;
    if not coalesce(enabled, true) then return; end if;
  end if;
  insert into notifications (user_id, type, title, body, data) values (p_user, p_type, p_title, p_body, p_data);
end $$;
revoke execute on function public.notify(uuid, text, text, text, jsonb) from public, anon, authenticated;

create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$
begin new.updated_at := now(); return new; end $$;

-- ---------------------------------------------------------------------
-- Personel / yönetici kullanıcı adı → e-posta çözümleme (giriş öncesi)
-- NOT: Canlı ortamda kullanıcı adı taramasını önlemek için hız sınırlamalı
-- bir Supabase Edge Function arkasından çağrılmalıdır.
-- ---------------------------------------------------------------------
create or replace function public.resolve_staff_email(p_identifier text) returns text
language plpgsql stable security definer set search_path = public as $$
declare
  v_id text := lower(trim(coalesce(p_identifier, '')));
  v_email text;
begin
  if v_id = '' then return null; end if;
  if position('@' in v_id) > 0 then
    return v_id;
  end if;
  select p.email into v_email
  from profiles p
  where lower(p.username) = v_id
    and p.role in ('staff', 'admin')
    and not p.is_blocked
  limit 1;
  if v_email is not null then return v_email; end if;
  select s.email into v_email
  from staff_invites s
  where lower(s.username) = v_id
  limit 1;
  return v_email;
end $$;
grant execute on function public.resolve_staff_email(text) to anon, authenticated;

-- ---------------------------------------------------------------------
-- Kayıt (v2): öğrenci için GSB Wi-Fi + Malatya konumu yeterli; .edu.tr opsiyonel rozet.
-- Davetli personel için istisna (harici ağ / konum kontrolü yok).
-- NOT: İstemci SSID ve konum doğrulaması tek başına taklit edilebilir. Canlı ortamda
-- ilk kayıt isteğini Supabase Edge Function üzerinden geçirerek istemcinin
-- çıkış IP'sini `gsb_network_rules.allowed_cidrs` ile sunucuda doğrulayın.
-- ---------------------------------------------------------------------
create or replace function public.enforce_signup_domain() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_enforce_gsb boolean := true;
begin
  if exists (select 1 from staff_invites where lower(email) = lower(new.email)) then
    return new;
  end if;
  select coalesce((value)::boolean, true) into v_enforce_gsb
  from app_settings where key = 'gsb_enforce_registration';
  if v_enforce_gsb then
    if not coalesce((new.raw_user_meta_data ->> 'registered_via_gsb')::boolean, false) then
      raise exception 'İlk öğrenci kaydı yalnızca GSB Wi-Fi ağına bağlıyken yapılabilir.';
    end if;
    if not coalesce((new.raw_user_meta_data ->> 'registered_in_malatya')::boolean, false) then
      raise exception 'İlk öğrenci kaydı yalnızca Malatya sınırları içerisindeyken yapılabilir.';
    end if;
  end if;
  return new;
end $$;

create trigger trg_enforce_signup_domain
  before insert on auth.users
  for each row execute function public.enforce_signup_domain();

create or replace function public.resolve_dorm_from_portal_name(p_raw text) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare
  v_norm text := lower(coalesce(p_raw, ''));
  v_id uuid;
begin
  v_norm := translate(v_norm, 'İIıĞğÜüŞşÖöÇç', 'iiigguussoocc');
  v_norm := trim(regexp_replace(v_norm, '[^a-z0-9]+', ' ', 'g'));
  if v_norm = '' then return null; end if;

  if v_norm like '%esref bitlis%' then
    select id into v_id from dormitories where name ilike '%Eşref Bitlis%' limit 1;
  elsif v_norm like '%ilhan akinci%' then
    select id into v_id from dormitories where name ilike '%İlhan Akıncı%' limit 1;
  elsif v_norm like '%malatya kiz%' then
    select id into v_id from dormitories where name ilike '%Malatya Kız%' limit 1;
  elsif v_norm like '%gozde%' then
    select id into v_id from dormitories where name ilike '%Gözde%' limit 1;
  elsif v_norm like '%battalgazi erkek%' or v_norm like '%battalgazi ogrenci%' or v_norm like '%battalgazi yurdu%' then
    select id into v_id from dormitories where name ilike '%Battalgazi%' limit 1;
  elsif v_norm like '%beydagi a%' then
    select id into v_id from dormitories where name ilike '%Beydağı A%' limit 1;
  elsif v_norm like '%beydagi b%' then
    select id into v_id from dormitories where name ilike '%Beydağı B%' limit 1;
  end if;
  return v_id;
end $$;
revoke execute on function public.resolve_dorm_from_portal_name(text) from public, anon, authenticated;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  inv staff_invites;
  v_is_edu boolean := lower(new.email) like '%.edu.tr';
  v_dorm_id uuid;
begin
  select * into inv from staff_invites where lower(email) = lower(new.email);
  if found then
    insert into profiles (id, email, username, role, dormitory_id, full_name, is_verified, is_edu_verified)
    values (new.id, new.email, nullif(lower(trim(inv.username)), ''), inv.role, inv.dormitory_id, inv.full_name, true, v_is_edu);
  else
    v_dorm_id := resolve_dorm_from_portal_name(new.raw_user_meta_data ->> 'detected_dorm_name');
    insert into profiles (
      id, email, role, full_name, dormitory_id, is_verified,
      edu_email, is_edu_verified,
      registered_via_gsb, registered_in_malatya,
      registered_wifi_ssid, registered_lat, registered_lng, registered_ip
    )
    values (
      new.id,
      new.email,
      'student',
      nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
      v_dorm_id,
      (new.email_confirmed_at is not null),
      case when v_is_edu then lower(new.email) else null end,
      v_is_edu and (new.email_confirmed_at is not null),
      coalesce((new.raw_user_meta_data ->> 'registered_via_gsb')::boolean, false),
      coalesce((new.raw_user_meta_data ->> 'registered_in_malatya')::boolean, false),
      nullif(trim(new.raw_user_meta_data ->> 'registered_wifi_ssid'), ''),
      nullif(new.raw_user_meta_data ->> 'registered_lat', '')::double precision,
      nullif(new.raw_user_meta_data ->> 'registered_lng', '')::double precision,
      nullif(trim(new.raw_user_meta_data ->> 'registered_ip'), '')
    );
  end if;
  return new;
end $$;

create trigger trg_handle_new_user
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Öğrenci e-posta OTP onaylandığında `is_verified` (ve .edu.tr ise `is_edu_verified`) alanını aç
create or replace function public.sync_email_verified() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.email_confirmed_at is not null and old.email_confirmed_at is null then
    update profiles
    set is_verified = true,
        is_edu_verified = case when lower(new.email) like '%.edu.tr' then true else is_edu_verified end,
        edu_email = case when lower(new.email) like '%.edu.tr' then lower(new.email) else edu_email end
    where id = new.id;
  end if;
  return new;
end $$;

create trigger trg_sync_email_verified
  after update of email_confirmed_at on auth.users
  for each row execute function public.sync_email_verified();

-- Kullanıcılar rol / engel / doğrulama / GSB & Malatya kayıt kanıtı / kullanıcı adı alanlarını değiştiremez
create or replace function public.protect_profile_columns() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.updated_at := now();
  if auth.uid() is not null and not is_admin() then
    new.role := old.role;
    new.is_blocked := old.is_blocked;
    new.is_verified := old.is_verified;
    new.edu_email := old.edu_email;
    new.is_edu_verified := old.is_edu_verified;
    new.email := old.email;
    new.username := old.username;
    new.registered_via_gsb := old.registered_via_gsb;
    new.registered_in_malatya := old.registered_in_malatya;
    new.registered_wifi_ssid := old.registered_wifi_ssid;
    new.registered_lat := old.registered_lat;
    new.registered_lng := old.registered_lng;
    new.registered_ip := old.registered_ip;
    if old.role = 'staff' or (old.role = 'student' and old.registered_via_gsb and old.dormitory_id is not null) then
      new.dormitory_id := old.dormitory_id;
    end if;
  end if;
  -- blok, seçilen yurda ait olmalı
  if new.block_id is not null and not exists (
      select 1 from dorm_blocks where id = new.block_id and dormitory_id = new.dormitory_id) then
    new.block_id := null;
  end if;
  return new;
end $$;

create trigger trg_protect_profile_columns
  before update on public.profiles
  for each row execute function public.protect_profile_columns();

-- Genel updated_at tetikleyicileri
create trigger trg_announcements_touch before update on public.announcements
  for each row execute function public.touch_updated_at();
create trigger trg_tickets_touch before update on public.tickets
  for each row execute function public.touch_updated_at();
create trigger trg_canteen_touch before update on public.canteen_items
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------
-- Çamaşır makinelerini yurt kapasitesine göre senkronize et
-- ---------------------------------------------------------------------
create or replace function public.sync_laundry_machines() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into laundry_machines (dormitory_id, number)
  select new.id, g from generate_series(1, new.laundry_machine_count) g
  on conflict (dormitory_id, number) do nothing;
  delete from laundry_machines where dormitory_id = new.id and number > new.laundry_machine_count;
  return new;
end $$;

create trigger trg_sync_laundry_machines
  after insert or update of laundry_machine_count on public.dormitories
  for each row execute function public.sync_laundry_machines();

-- ---------------------------------------------------------------------
-- Duyuru yayınlanınca ilgili öğrencilere bildirim
-- ---------------------------------------------------------------------
create or replace function public.on_announcement_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  for r in
    select id from profiles
    where role = 'student' and not is_blocked and dormitory_id = new.dormitory_id
      and (cardinality(new.target_block_ids) = 0 or block_id = any (new.target_block_ids))
  loop
    perform notify(r.id, 'announcement',
      case when new.is_urgent then '🚨 ' || new.title else new.title end,
      left(new.body, 140), jsonb_build_object('announcement_id', new.id));
  end loop;
  return new;
end $$;

create trigger trg_announcement_created
  after insert on public.announcements
  for each row execute function public.on_announcement_created();

-- ---------------------------------------------------------------------
-- Bilet: ilk olay + personel bildirimi
-- ---------------------------------------------------------------------
create or replace function public.on_ticket_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  insert into ticket_events (ticket_id, author_id, author_is_staff, status, message)
  values (new.id, new.user_id, false, 'iletildi', 'Talebiniz iletildi.');
  for r in select id from profiles where role = 'staff' and dormitory_id = new.dormitory_id loop
    perform notify(r.id, 'staff_ticket',
      case new.kind when 'ariza' then 'Yeni arıza talebi' else 'Yeni şikayet / öneri' end,
      new.category, jsonb_build_object('ticket_id', new.id));
  end loop;
  return new;
end $$;

create trigger trg_ticket_created
  after insert on public.tickets
  for each row execute function public.on_ticket_created();

-- Personelin biletleri yanıtlaması / durum güncellemesi
create or replace function public.staff_respond_ticket(
  p_ticket uuid, p_status ticket_status, p_message text default null)
returns void language plpgsql security definer set search_path = public as $$
declare t tickets;
begin
  select * into t from tickets where id = p_ticket;
  if not found then raise exception 'Talep bulunamadı.'; end if;
  perform require_staff_of(t.dormitory_id);
  update tickets set status = p_status where id = p_ticket;
  insert into ticket_events (ticket_id, author_id, author_is_staff, status, message)
  values (p_ticket, auth.uid(), true, p_status, nullif(trim(coalesce(p_message, '')), ''));
  perform notify(t.user_id, 'ticket', 'Talebiniz güncellendi',
    coalesce(nullif(trim(coalesce(p_message, '')), ''), 'Durum: ' || p_status::text),
    jsonb_build_object('ticket_id', p_ticket));
end $$;

-- ---------------------------------------------------------------------
-- Çamaşırhane RPC'leri
-- ---------------------------------------------------------------------
create or replace function public.start_laundry(p_machine uuid, p_minutes integer)
returns void language plpgsql security definer set search_path = public as $$
declare
  uid uuid := require_student();
  m laundry_machines;
  max_per_user integer;
  grace integer;
  active_count integer;
begin
  if p_minutes is null or p_minutes < 10 or p_minutes > 240 then
    raise exception 'Süre 10 dakika ile 4 saat arasında olmalıdır.';
  end if;
  select coalesce((value #>> '{}')::int, 1) into max_per_user from app_settings where key = 'laundry_max_per_user';
  select coalesce((value #>> '{}')::int, 10) into grace from app_settings where key = 'laundry_grace_minutes';
  max_per_user := coalesce(max_per_user, 1);
  grace := coalesce(grace, 10);

  select * into m from laundry_machines where id = p_machine for update;
  if not found or m.dormitory_id <> my_dorm() then raise exception 'Makine bulunamadı.'; end if;
  if m.status = 'arizali' then raise exception 'Bu makine arızalı.'; end if;
  if m.status = 'dolu' and m.ends_at + make_interval(mins => grace) > now() then
    raise exception 'Bu makine şu an dolu.';
  end if;

  select count(*) into active_count from laundry_sessions
  where user_id = uid and released_at is null and ends_at > now();
  if active_count >= max_per_user then
    raise exception 'Aynı anda en fazla % makineyi kullanabilirsiniz.', max_per_user;
  end if;

  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  insert into laundry_sessions (machine_id, user_id, ends_at)
  values (p_machine, uid, now() + make_interval(mins => p_minutes));
  update laundry_machines
     set status = 'dolu', ends_at = now() + make_interval(mins => p_minutes), updated_at = now()
   where id = p_machine;
end $$;

create or replace function public.finish_laundry(p_machine uuid)
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student();
begin
  if not exists (select 1 from laundry_sessions
                 where machine_id = p_machine and user_id = uid and released_at is null) then
    raise exception 'Bu makineyi siz başlatmadınız.';
  end if;
  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  update laundry_machines set status = 'bos', ends_at = null, updated_at = now() where id = p_machine;
end $$;

create or replace function public.staff_set_machine_status(p_machine uuid, p_status machine_status)
returns void language plpgsql security definer set search_path = public as $$
declare m laundry_machines;
begin
  if p_status = 'dolu' then raise exception 'Personel makineyi yalnızca Boş veya Arızalı yapabilir.'; end if;
  select * into m from laundry_machines where id = p_machine;
  if not found then raise exception 'Makine bulunamadı.'; end if;
  perform require_staff_of(m.dormitory_id);
  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  update laundry_machines set status = p_status, ends_at = null, updated_at = now() where id = p_machine;
end $$;

-- Her dakika çalışır (pg_cron): biten makineler için bildirim + otomatik boşalt
create or replace function public.laundry_tick() returns void
language plpgsql security definer set search_path = public as $$
declare r record; grace integer;
begin
  select coalesce((value #>> '{}')::int, 10) into grace from app_settings where key = 'laundry_grace_minutes';
  grace := coalesce(grace, 10);
  for r in
    select s.id, s.user_id, mm.number, mm.id as machine_id
    from laundry_sessions s join laundry_machines mm on mm.id = s.machine_id
    where s.notified = false and s.released_at is null and s.ends_at <= now()
  loop
    perform notify(r.user_id, 'laundry', 'Çamaşırınız bitti',
      r.number || ' numaralı makine tamamlandı.', jsonb_build_object('machine_id', r.machine_id));
    update laundry_sessions set notified = true where id = r.id;
  end loop;

  update laundry_sessions set released_at = now()
   where released_at is null and ends_at + make_interval(mins => grace) < now();
  update laundry_machines
     set status = 'bos', ends_at = null, updated_at = now()
   where status = 'dolu' and ends_at + make_interval(mins => grace) < now();
end $$;

-- ---------------------------------------------------------------------
-- Becayiş: otomatik çapraz eşleşme, talep akışı, tamamlama
-- ---------------------------------------------------------------------
create or replace function public.ensure_pair_conversation(
  p_kind conversation_kind, p_ref uuid, p_a uuid, p_b uuid, p_title text)
returns uuid language plpgsql security definer set search_path = public as $$
declare cid uuid;
begin
  select c.id into cid from conversations c
  where c.kind = p_kind and c.ref_id = p_ref and not c.is_group
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = p_a)
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = p_b)
  limit 1;
  if cid is null then
    insert into conversations (kind, ref_id, title) values (p_kind, p_ref, p_title) returning id into cid;
    insert into conversation_members (conversation_id, user_id) values (cid, p_a), (cid, p_b);
  end if;
  return cid;
end $$;
revoke execute on function public.ensure_pair_conversation(conversation_kind, uuid, uuid, uuid, text)
  from public, anon, authenticated;

create or replace function public.ensure_group_conversation(
  p_ref uuid, p_owner uuid, p_member uuid, p_title text)
returns uuid language plpgsql security definer set search_path = public as $$
declare cid uuid;
begin
  select id into cid from conversations where kind = 'post' and ref_id = p_ref and is_group limit 1;
  if cid is null then
    insert into conversations (kind, ref_id, title, is_group) values ('post', p_ref, p_title, true) returning id into cid;
    insert into conversation_members (conversation_id, user_id) values (cid, p_owner);
  end if;
  insert into conversation_members (conversation_id, user_id) values (cid, p_member) on conflict do nothing;
  return cid;
end $$;
revoke execute on function public.ensure_group_conversation(uuid, uuid, uuid, text)
  from public, anon, authenticated;

create or replace function public.on_swap_listing_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare b record; n integer;
begin
  if new.status <> 'active' then return new; end if;
  for b in
    select * from swap_listings l
    where l.status = 'active' and l.expires_at > now() and l.user_id <> new.user_id
      and l.from_dorm_id = any (new.target_dorm_ids)
      and new.from_dorm_id = any (l.target_dorm_ids)
  loop
    insert into swap_matches (listing_a, listing_b)
    values (least(new.id, b.id), greatest(new.id, b.id)) on conflict do nothing;
    get diagnostics n = row_count;
    if n > 0 then
      perform notify(new.user_id, 'swap', 'Birebir becayiş eşleşmesi bulundu!',
        'Karşılıklı yer değişimi yapabileceğiniz bir ilan var.', jsonb_build_object('listing_id', b.id));
      perform notify(b.user_id, 'swap', 'Birebir becayiş eşleşmesi bulundu!',
        'Karşılıklı yer değişimi yapabileceğiniz bir ilan var.', jsonb_build_object('listing_id', new.id));
    end if;
  end loop;
  return new;
end $$;

create trigger trg_swap_listing_created
  after insert on public.swap_listings
  for each row execute function public.on_swap_listing_created();

create or replace function public.on_swap_request_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  select user_id into owner from swap_listings where id = new.listing_id;
  perform notify(owner, 'swap', 'Yeni becayiş talebi', 'İlanınıza bir becayiş talebi geldi.',
    jsonb_build_object('request_id', new.id, 'listing_id', new.listing_id));
  return new;
end $$;

create trigger trg_swap_request_created
  after insert on public.swap_requests
  for each row execute function public.on_swap_request_created();

create or replace function public.respond_swap_request(p_request uuid, p_accept boolean)
returns uuid language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); r swap_requests; l swap_listings; cid uuid;
begin
  select * into r from swap_requests where id = p_request for update;
  if not found then raise exception 'Talep bulunamadı.'; end if;
  select * into l from swap_listings where id = r.listing_id;
  if l.user_id <> uid then raise exception 'Bu talebi yanıtlama yetkiniz yok.'; end if;
  if r.status <> 'pending' then raise exception 'Talep zaten yanıtlanmış.'; end if;
  if p_accept then
    update swap_requests set status = 'accepted' where id = p_request;
    cid := ensure_pair_conversation('swap', l.id, uid, r.requester_id, 'Becayiş görüşmesi');
    perform notify(r.requester_id, 'swap', 'Becayiş talebiniz onaylandı',
      'Artık sohbet üzerinden iletişime geçebilirsiniz.', jsonb_build_object('conversation_id', cid));
    return cid;
  else
    update swap_requests set status = 'rejected' where id = p_request;
    perform notify(r.requester_id, 'swap', 'Becayiş talebiniz reddedildi', null, '{}'::jsonb);
    return null;
  end if;
end $$;

create or replace function public.complete_swap(p_request uuid)
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); r swap_requests; l swap_listings; other uuid;
begin
  select * into r from swap_requests where id = p_request for update;
  if not found then raise exception 'Talep bulunamadı.'; end if;
  select * into l from swap_listings where id = r.listing_id;
  if uid not in (l.user_id, r.requester_id) then raise exception 'Yetkiniz yok.'; end if;
  if r.status <> 'accepted' then raise exception 'Yalnızca onaylanmış talepler tamamlanabilir.'; end if;
  update swap_requests set status = 'completed' where id = p_request;
  update swap_listings set status = 'matched'
   where status = 'active' and user_id in (l.user_id, r.requester_id);
  other := case when uid = l.user_id then r.requester_id else l.user_id end;
  perform notify(other, 'swap', 'Becayiş tamamlandı', 'Karşı taraf eşleşmeyi tamamlandı olarak işaretledi.', '{}'::jsonb);
end $$;

-- ---------------------------------------------------------------------
-- Topluluk ilanları
-- ---------------------------------------------------------------------
create or replace function public.set_post_defaults() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.dormitory_id := my_dorm();
  new.user_id := auth.uid();
  if new.expires_at is null then
    new.expires_at := case new.kind
      when 'borrow' then now() + interval '24 hours'
      when 'game'   then coalesce(new.starts_at, now()) + interval '1 hour'
      when 'cargo'  then now() + interval '7 days'
      when 'ride'   then coalesce(new.starts_at, now() + interval '1 day') + interval '2 hours'
      else now() + interval '30 days' end;
  end if;
  return new;
end $$;

create trigger trg_set_post_defaults
  before insert on public.community_posts
  for each row execute function public.set_post_defaults();

create or replace function public.join_post(p_post uuid, p_message text default null)
returns text language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); p community_posts;
begin
  select * into p from community_posts where id = p_post for update;
  if not found or p.status <> 'open' or (p.expires_at is not null and p.expires_at < now()) then
    raise exception 'İlan artık aktif değil.';
  end if;
  if p.user_id = uid then raise exception 'Kendi ilanınıza katılamazsınız.'; end if;
  if p.kind in ('borrow', 'cargo', 'group_order') and p.dormitory_id <> my_dorm() then
    raise exception 'Bu ilan yalnızca aynı yurttaki öğrencilere açıktır.';
  end if;
  if exists (select 1 from post_responses where post_id = p_post and user_id = uid) then
    raise exception 'Bu ilana zaten talepte bulundunuz.';
  end if;

  if p.kind in ('game', 'ride', 'group_order') then
    if p.capacity is not null and p.joined_count >= p.capacity then raise exception 'Kontenjan dolu.'; end if;
    insert into post_responses (post_id, user_id, status, message) values (p_post, uid, 'accepted', p_message);
    update community_posts
       set joined_count = joined_count + 1,
           status = case when capacity is not null and joined_count + 1 >= capacity
                         then 'closed'::post_status else status end
     where id = p_post;
    perform ensure_group_conversation(p_post, p.user_id, uid, p.title);
    perform notify(p.user_id, 'post', 'Yeni katılımcı', p.title, jsonb_build_object('post_id', p_post));
    return 'joined';
  end if;

  insert into post_responses (post_id, user_id, status, message) values (p_post, uid, 'pending', p_message);
  perform notify(p.user_id, 'post', 'İlanınıza yeni talep geldi', p.title, jsonb_build_object('post_id', p_post));
  return 'pending';
end $$;

create or replace function public.respond_post(p_post uuid, p_user uuid, p_accept boolean)
returns uuid language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); p community_posts; cid uuid;
begin
  select * into p from community_posts where id = p_post for update;
  if not found or p.user_id <> uid then raise exception 'Bu ilan üzerinde yetkiniz yok.'; end if;
  if not exists (select 1 from post_responses where post_id = p_post and user_id = p_user and status = 'pending') then
    raise exception 'Bekleyen talep bulunamadı.';
  end if;
  if p_accept then
    update post_responses set status = 'accepted' where post_id = p_post and user_id = p_user;
    update community_posts set joined_count = joined_count + 1 where id = p_post;
    if p.kind in ('cargo', 'borrow') then
      update community_posts set status = 'closed' where id = p_post;
    end if;
    cid := ensure_pair_conversation('post', p_post, uid, p_user, p.title);
    perform notify(p_user, 'post', 'Talebiniz onaylandı', p.title,
      jsonb_build_object('post_id', p_post, 'conversation_id', cid));
    return cid;
  end if;
  update post_responses set status = 'rejected' where post_id = p_post and user_id = p_user;
  perform notify(p_user, 'post', 'Talebiniz reddedildi', p.title, jsonb_build_object('post_id', p_post));
  return null;
end $$;

-- ---------------------------------------------------------------------
-- Günlük yemekhane yorum saat penceresi (Europe/Istanbul)
-- 06:00–16:00: kahvalti | 16:00–23:00: aksam | diğer saatler: kapalı (null)
-- ---------------------------------------------------------------------
create or replace function public.current_meal_comment_kind(p_ts timestamptz default now()) returns meal_kind
language sql stable set search_path = public as $$
  select case
    when (p_ts at time zone 'Europe/Istanbul')::time >= time '06:00'
         and (p_ts at time zone 'Europe/Istanbul')::time < time '16:00' then 'kahvalti'::meal_kind
    when (p_ts at time zone 'Europe/Istanbul')::time >= time '16:00'
         and (p_ts at time zone 'Europe/Istanbul')::time < time '23:00' then 'aksam'::meal_kind
    else null
  end
$$;

-- ---------------------------------------------------------------------
-- Öğrenci toplu forumu: maks. 3 gün ömür, yorum süresi ve sayaç bakımı
-- ---------------------------------------------------------------------
create or replace function public.enforce_forum_topic_expiry() returns trigger
language plpgsql as $$
begin
  if new.expires_at is null or new.expires_at > new.created_at + interval '3 days' then
    new.expires_at := new.created_at + interval '3 days';
  end if;
  return new;
end $$;

create trigger trg_enforce_forum_topic_expiry
  before insert on public.forum_topics
  for each row execute function public.enforce_forum_topic_expiry();

create or replace function public.check_forum_comment_insert() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.user_id := auth.uid();
  if not exists (select 1 from forum_topics where id = new.topic_id and expires_at > now()) then
    raise exception 'Bu forum başlığının süresi dolmuş.';
  end if;
  if new.parent_comment_id is not null and not exists (
    select 1 from forum_comments where id = new.parent_comment_id and topic_id = new.topic_id
  ) then
    raise exception 'Yanıtlanan yorum bu başlığa ait değil.';
  end if;
  return new;
end $$;

create trigger trg_check_forum_comment_insert
  before insert on public.forum_comments
  for each row execute function public.check_forum_comment_insert();

create or replace function public.sync_forum_reply_count() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_topic uuid := coalesce(new.topic_id, old.topic_id);
begin
  update forum_topics
  set reply_count = (select count(*) from forum_comments where topic_id = v_topic)
  where id = v_topic;
  return null;
end $$;

create trigger trg_sync_forum_reply_count
  after insert or delete on public.forum_comments
  for each row execute function public.sync_forum_reply_count();

-- ---------------------------------------------------------------------
-- Mezat (Satılık / Kiralık): atomik ilan oluşturma + sohbet başlatma
-- ---------------------------------------------------------------------
create or replace function public.create_mezat_item(
  p_listing_type  text,
  p_category      text,
  p_title         text,
  p_description   text,
  p_price         numeric,
  p_rental_period text,
  p_phone         text default null,
  p_photo_urls    text[] default '{}'
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_item_id uuid;
  v_digits text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
begin
  perform require_student();
  if p_listing_type = 'kiralik' and coalesce(p_rental_period, '') not in ('gunluk', 'haftalik', 'aylik') then
    raise exception 'Kiralık ilanlarda kira periyodu seçilmelidir.';
  end if;
  insert into mezat_items (user_id, dormitory_id, listing_type, category, title, description, price, rental_period, photo_urls)
  values (
    auth.uid(),
    my_dorm(),
    p_listing_type,
    coalesce(nullif(trim(p_category), ''), 'Diğer'),
    trim(p_title),
    trim(p_description),
    p_price,
    case when p_listing_type = 'kiralik' then p_rental_period else null end,
    coalesce(p_photo_urls, '{}')
  )
  returning id into v_item_id;

  if char_length(v_digits) >= 10 then
    insert into mezat_contacts (item_id, owner_id, contact_phone)
    values (v_item_id, auth.uid(), trim(p_phone));
  end if;
  return v_item_id;
end $$;
grant execute on function public.create_mezat_item(text, text, text, text, numeric, text, text, text[]) to authenticated;

create or replace function public.start_mezat_chat(p_item_id uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_item mezat_items;
  v_conv uuid;
begin
  perform require_student();
  select * into v_item from mezat_items where id = p_item_id and status = 'active';
  if not found then raise exception 'İlan bulunamadı veya artık aktif değil.'; end if;
  if v_item.user_id = auth.uid() then raise exception 'Kendi ilanına mesaj gönderemezsin.'; end if;

  select c.id into v_conv
  from conversations c
  where c.kind = 'mezat'
    and c.ref_id = p_item_id
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = auth.uid())
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = v_item.user_id)
  limit 1;

  if v_conv is not null then return v_conv; end if;

  insert into conversations (kind, ref_id, title, is_group)
  values ('mezat', p_item_id, 'Mezat: ' || left(v_item.title, 60), false)
  returning id into v_conv;

  insert into conversation_members (conversation_id, user_id)
  values (v_conv, auth.uid()), (v_conv, v_item.user_id);
  return v_conv;
end $$;
grant execute on function public.start_mezat_chat(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Süresi dolanları temizle (pg_cron: her 15 dk)
-- ---------------------------------------------------------------------
create or replace function public.cleanup_expired() returns void
language plpgsql security definer set search_path = public as $$
begin
  update community_posts set status = 'closed' where status = 'open' and expires_at < now();
  delete from community_posts where kind in ('game', 'borrow') and expires_at < now() - interval '1 day';
  update swap_listings set status = 'archived' where status = 'active' and expires_at < now();
  delete from forum_topics where expires_at <= now();
  delete from meal_comments where meal_date < (now() at time zone 'Europe/Istanbul')::date - 7;
  delete from notifications where created_at < now() - interval '60 days';
end $$;

-- ---------------------------------------------------------------------
-- Mesajlaşma: gönderen üye olmalı, engelli kullanıcı yazamaz
-- ---------------------------------------------------------------------
create or replace function public.check_message_sender() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.sender_id := auth.uid();
  if not is_conversation_member(new.conversation_id)
     or exists (select 1 from profiles where id = auth.uid() and is_blocked) then
    raise exception 'Bu sohbete mesaj gönderemezsiniz.';
  end if;
  return new;
end $$;

create trigger trg_check_message_sender
  before insert on public.messages
  for each row execute function public.check_message_sender();

-- ---------------------------------------------------------------------
-- GÖRÜNÜMLER (sahip yetkisiyle çalışır; filtreler içeride uygulanır)
-- ---------------------------------------------------------------------

-- Öğrencilerin birbirinin açık profilini (ad, bölüm, sınıf) görmesi için
create view public.public_profiles as
select p.id, p.full_name, p.department, p.class_year, p.is_verified, p.dormitory_id, p.avatar_url
from profiles p
where p.role = 'student' and (is_active_student() or is_admin());

-- Yemek özet istatistikleri (ortalama puan, katılım oranları)
create view public.meal_stats as
select m.id as meal_id,
       m.dormitory_id,
       coalesce((select round(avg(r.rating)::numeric, 2) from meal_ratings r where r.meal_id = m.id), 0) as avg_rating,
       (select count(*) from meal_ratings r where r.meal_id = m.id) as rating_count,
       (select count(*) from meal_attendance a where a.meal_id = m.id and a.ate_in_cafeteria) as ate_in,
       (select count(*) from meal_attendance a where a.meal_id = m.id and not a.ate_in_cafeteria) as ate_out
from meals m
where m.dormitory_id = my_dorm() or is_admin();

-- Menü talepleri: +1 destek sayısı ve kendi desteğim
create view public.meal_request_view as
select r.id, r.dormitory_id, r.body, r.created_at,
       (select count(*) from meal_request_supports s where s.request_id = r.id) as support_count,
       exists (select 1 from meal_request_supports s where s.request_id = r.id and s.user_id = auth.uid()) as supported_by_me,
       (r.user_id = auth.uid()) as is_mine
from meal_requests r
where r.dormitory_id = my_dorm() or is_admin();

-- Personelin gördüğü biletler: anonim biletlerde kimlik ve oda gizlenir
create view public.staff_tickets as
select t.id, t.dormitory_id, t.kind, t.category, t.block_name,
       case when t.is_anonymous then null else t.room_no end as room_no,
       t.description, t.photo_urls, t.status, t.is_anonymous,
       case when t.is_anonymous then null else (select p.full_name from profiles p where p.id = t.user_id) end as requester_name,
       t.created_at, t.updated_at
from tickets t
where is_admin() or (is_staff() and t.dormitory_id = my_dorm());

create view public.staff_ticket_events as
select e.id, e.ticket_id, e.author_is_staff, e.status, e.message, e.created_at
from ticket_events e join tickets t on t.id = e.ticket_id
where is_admin() or (is_staff() and t.dormitory_id = my_dorm());

-- Mekan puan ortalamaları
create view public.place_view as
select pl.*,
       coalesce((select round(avg(v.rating)::numeric, 2) from place_votes v where v.place_id = pl.id), 0) as avg_rating,
       (select count(*) from place_votes v where v.place_id = pl.id) as vote_count,
       (select v.rating from place_votes v where v.place_id = pl.id and v.user_id = auth.uid()) as my_rating
from places pl
where is_active_student() or is_admin();

-- Sistem yöneticisi raporları
create view public.admin_ticket_stats as
select d.id as dormitory_id, d.name as dormitory_name, t.kind, t.status, count(*) as total
from tickets t join dormitories d on d.id = t.dormitory_id
where is_admin()
group by d.id, d.name, t.kind, t.status;


-- >>> DOSYA: 0003_rls_storage.sql <<<
-- =====================================================================
-- 0003: Row Level Security, Storage, Realtime ve zamanlanmış görevler
-- =====================================================================

-- Tüm tablolarda RLS aç
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- ---- Yurtlar & bloklar ------------------------------------------------
create policy dorms_read   on public.dormitories for select to authenticated using (true);
create policy dorms_staff_update on public.dormitories for update to authenticated
  using (is_admin() or (is_staff() and id = my_dorm()))
  with check (is_admin() or (is_staff() and id = my_dorm()));
create policy dorms_admin_write on public.dormitories for all to authenticated
  using (is_admin()) with check (is_admin());

create policy blocks_read  on public.dorm_blocks for select to authenticated using (true);
create policy blocks_admin on public.dorm_blocks for all to authenticated
  using (is_admin()) with check (is_admin());

-- staff_invites yalnızca service_role / sistem yöneticisi
create policy invites_admin on public.staff_invites for all to authenticated
  using (is_admin()) with check (is_admin());

-- gsb_network_rules `allowed_cidrs` içerdiği için yalnızca yönetici / service_role erişir.
-- İstemciler hassas olmayan SSID desenlerini `app_settings` içinden okur.
create policy gsb_rules_admin on public.gsb_network_rules for all to authenticated
  using (is_admin()) with check (is_admin());

-- ---- Profiller ----------------------------------------------------------
create policy profiles_self_read   on public.profiles for select to authenticated using (id = auth.uid() or is_admin());
create policy profiles_self_update on public.profiles for update to authenticated
  using (id = auth.uid() or is_admin()) with check (id = auth.uid() or is_admin());

create policy tokens_own on public.device_tokens for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy settings_read  on public.app_settings for select to authenticated using (true);
create policy settings_anon_gsb_read on public.app_settings for select to anon
  using (key in ('gsb_enforce_registration', 'gsb_allowed_ssids'));
create policy settings_admin on public.app_settings for all to authenticated
  using (is_admin()) with check (is_admin());

create policy notif_own_read   on public.notifications for select to authenticated using (user_id = auth.uid());
create policy notif_admin_read on public.notifications for select to authenticated using (is_admin());
create policy notif_admin_insert on public.notifications for insert to authenticated with check (is_admin());
create policy notif_own_update on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notif_own_delete on public.notifications for delete to authenticated using (user_id = auth.uid());

-- Günlük yemekhane yorumları: yalnızca aktif öğrenciler kendi yurdu + bugün + açık saat penceresi
create policy meal_comments_read on public.meal_comments for select to authenticated using (
  is_admin()
  or (
    is_active_student()
    and dormitory_id = my_dorm()
    and meal_date = (now() at time zone 'Europe/Istanbul')::date
    and kind = current_meal_comment_kind()
  )
);
create policy meal_comments_insert on public.meal_comments for insert to authenticated with check (
  is_active_student()
  and user_id = auth.uid()
  and dormitory_id = my_dorm()
  and meal_date = (now() at time zone 'Europe/Istanbul')::date
  and kind = current_meal_comment_kind()
);
create policy meal_comments_delete on public.meal_comments for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

-- ---- Duyurular ------------------------------------------------------------
create policy ann_read on public.announcements for select to authenticated using (
  is_admin() or (dormitory_id = my_dorm() and (
    is_staff()
    or cardinality(target_block_ids) = 0
    or my_block() = any (target_block_ids))));
create policy ann_staff_insert on public.announcements for insert to authenticated
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));
create policy ann_staff_update on public.announcements for update to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));
create policy ann_staff_delete on public.announcements for delete to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()));

-- ---- Yemek ------------------------------------------------------------------
create policy meals_read on public.meals for select to authenticated
  using (is_admin() or dormitory_id = my_dorm());
create policy meals_staff_write on public.meals for all to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));

create policy ratings_own_read on public.meal_ratings for select to authenticated using (user_id = auth.uid());
create policy ratings_insert on public.meal_ratings for insert to authenticated with check (
  user_id = auth.uid() and is_active_student()
  and exists (select 1 from meals m where m.id = meal_id and m.dormitory_id = my_dorm()));
create policy ratings_own_update on public.meal_ratings for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and is_active_student());

create policy attendance_own_read on public.meal_attendance for select to authenticated using (user_id = auth.uid());
create policy attendance_insert on public.meal_attendance for insert to authenticated with check (
  user_id = auth.uid() and is_active_student()
  and exists (select 1 from meals m where m.id = meal_id and m.dormitory_id = my_dorm()));
create policy attendance_update on public.meal_attendance for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy mreq_insert on public.meal_requests for insert to authenticated
  with check (user_id = auth.uid() and is_active_student() and dormitory_id = my_dorm());
create policy mreq_own_delete on public.meal_requests for delete to authenticated
  using (user_id = auth.uid() or is_admin()
         or (is_staff() and dormitory_id = my_dorm()));
create policy msup_own on public.meal_request_supports for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and is_active_student()
    and exists (select 1 from meal_requests r where r.id = request_id and r.dormitory_id = my_dorm()));

-- ---- Biletler ---------------------------------------------------------------
-- Öğrenci yalnızca kendi biletlerini görür. Personel `staff_tickets` görünümünü kullanır.
create policy tickets_own_read on public.tickets for select to authenticated using (user_id = auth.uid());
create policy tickets_insert on public.tickets for insert to authenticated with check (
  user_id = auth.uid() and is_active_student() and dormitory_id = my_dorm() and status = 'iletildi');
create policy tevents_own_read on public.ticket_events for select to authenticated
  using (exists (select 1 from tickets t where t.id = ticket_id and t.user_id = auth.uid()));

-- ---- Çamaşırhane --------------------------------------------------------------
create policy machines_read on public.laundry_machines for select to authenticated
  using (is_admin() or dormitory_id = my_dorm());
create policy lsessions_own_read on public.laundry_sessions for select to authenticated using (user_id = auth.uid());

-- ---- Kantin & ulaşım -----------------------------------------------------------
create policy canteen_read on public.canteen_items for select to authenticated using (true);
create policy canteen_write on public.canteen_items for all to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));

create policy routes_read on public.transport_routes for select to authenticated using (true);
create policy routes_write on public.transport_routes for all to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));
create policy deps_read on public.transport_departures for select to authenticated using (true);
create policy deps_write on public.transport_departures for all to authenticated
  using (is_admin() or exists (select 1 from transport_routes r
         where r.id = route_id and is_staff() and r.dormitory_id = my_dorm()))
  with check (is_admin() or exists (select 1 from transport_routes r
         where r.id = route_id and is_staff() and r.dormitory_id = my_dorm()));

-- ---- Becayiş ------------------------------------------------------------------------
-- Yurt tipi (Kız/Erkek) uyumsuz ilanlar otomatik gizlenir. Memurlar erişemez.
create policy swap_read on public.swap_listings for select to authenticated using (
  user_id = auth.uid() or is_admin()
  or (is_active_student() and status = 'active' and expires_at > now()
      and dorm_type_of(from_dorm_id) = my_dorm_type()));
create policy swap_insert on public.swap_listings for insert to authenticated with check (
  user_id = auth.uid() and is_active_student() and from_dorm_id = my_dorm()
  and status = 'active' and dorms_all_of_type(target_dorm_ids, my_dorm_type()));
create policy swap_update_own on public.swap_listings for update to authenticated
  using (user_id = auth.uid() or is_admin())
  with check (user_id = auth.uid() or is_admin());
create policy swap_delete_own on public.swap_listings for delete to authenticated
  using (user_id = auth.uid() or is_admin());

create policy smatch_read on public.swap_matches for select to authenticated using (
  exists (select 1 from swap_listings l where l.id in (listing_a, listing_b) and l.user_id = auth.uid()));

create policy sreq_read on public.swap_requests for select to authenticated using (
  requester_id = auth.uid()
  or exists (select 1 from swap_listings l where l.id = listing_id and l.user_id = auth.uid()));
create policy sreq_insert on public.swap_requests for insert to authenticated with check (
  requester_id = auth.uid() and is_active_student() and status = 'pending'
  and exists (select 1 from swap_listings l where l.id = listing_id and l.status = 'active'
              and l.user_id <> auth.uid() and dorm_type_of(l.from_dorm_id) = my_dorm_type()));
create policy sreq_cancel on public.swap_requests for update to authenticated
  using (requester_id = auth.uid() and status = 'pending')
  with check (requester_id = auth.uid() and status = 'cancelled');

-- ---- Topluluk ilanları ---------------------------------------------------------------
create policy posts_read on public.community_posts for select to authenticated using (
  user_id = auth.uid() or is_admin()
  or (is_active_student() and status = 'open' and (expires_at is null or expires_at > now())
      and (kind in ('second_hand', 'ride', 'game', 'skill') or dormitory_id = my_dorm())));
create policy posts_insert on public.community_posts for insert to authenticated
  with check (user_id = auth.uid() and is_active_student() and status = 'open');
create policy posts_update_own on public.community_posts for update to authenticated
  using (user_id = auth.uid() or is_admin())
  with check (user_id = auth.uid() or is_admin());
create policy posts_delete_own on public.community_posts for delete to authenticated
  using (user_id = auth.uid() or is_admin());

create policy presp_read on public.post_responses for select to authenticated using (
  user_id = auth.uid()
  or exists (select 1 from community_posts p where p.id = post_id and p.user_id = auth.uid()));

-- ---- Sohbet ---------------------------------------------------------------------------
create policy conv_read on public.conversations for select to authenticated using (is_conversation_member(id));
create policy cmem_read on public.conversation_members for select to authenticated
  using (user_id = auth.uid() or is_conversation_member(conversation_id));
create policy msg_read on public.messages for select to authenticated using (is_conversation_member(conversation_id));
create policy msg_insert on public.messages for insert to authenticated
  with check (sender_id = auth.uid() and is_conversation_member(conversation_id));

-- ---- Öğrenci Toplu Forumu (hesap doğrulama kısıtı yok; memurlara kapalı) -------------
create policy forum_topics_read on public.forum_topics for select to authenticated using (
  is_admin()
  or (
    expires_at > now()
    and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  )
);
create policy forum_topics_insert on public.forum_topics for insert to authenticated with check (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  and user_id = auth.uid()
  and expires_at > now()
  and expires_at <= now() + interval '3 days'
);
create policy forum_topics_delete on public.forum_topics for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

create policy forum_comments_read on public.forum_comments for select to authenticated using (
  is_admin()
  or (
    exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
    and exists (select 1 from public.forum_topics t where t.id = topic_id and t.expires_at > now())
  )
);
create policy forum_comments_insert on public.forum_comments for insert to authenticated with check (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  and user_id = auth.uid()
  and exists (select 1 from public.forum_topics t where t.id = topic_id and t.expires_at > now())
);
create policy forum_comments_delete on public.forum_comments for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

-- ---- Mezat (Satılık & Kiralık — memurlara tamamen kapalı; telefon gizli) --------------
create policy mezat_items_read on public.mezat_items for select to authenticated using (
  is_admin() or (is_active_student() and status = 'active')
);
create policy mezat_items_insert on public.mezat_items for insert to authenticated with check (
  is_active_student() and user_id = auth.uid()
);
create policy mezat_items_update on public.mezat_items for update to authenticated
  using (user_id = auth.uid() or is_admin()) with check (user_id = auth.uid() or is_admin());
create policy mezat_items_delete on public.mezat_items for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

create policy mezat_contacts_owner_only on public.mezat_contacts for all to authenticated
  using (owner_id = auth.uid() or is_admin()) with check (owner_id = auth.uid() or is_admin());

-- ---- Mekanlar -------------------------------------------------------------------------
create policy places_read on public.places for select to authenticated using (is_active_student() or is_admin());
create policy places_insert on public.places for insert to authenticated
  with check (is_active_student() and created_by = auth.uid());
create policy places_update on public.places for update to authenticated
  using (created_by = auth.uid() or is_admin()) with check (created_by = auth.uid() or is_admin());
create policy places_delete on public.places for delete to authenticated
  using (created_by = auth.uid() or is_admin());

create policy pvotes_own on public.place_votes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid() and is_active_student());

-- ---- Kişisel araçlar -----------------------------------------------------------------
create policy leave_own on public.leave_entries for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notes_own on public.personal_notes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---- Moderasyon -----------------------------------------------------------------------
create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = auth.uid());
create policy reports_read_own on public.reports for select to authenticated
  using (reporter_id = auth.uid() or is_admin());
create policy reports_admin_update on public.reports for update to authenticated
  using (is_admin()) with check (is_admin());

-- =====================================================================
-- Görünüm / fonksiyon yetkileri
-- =====================================================================
revoke all on public.public_profiles, public.meal_stats, public.meal_request_view,
  public.staff_tickets, public.staff_ticket_events, public.place_view, public.admin_ticket_stats
  from anon;
grant select on public.public_profiles, public.meal_stats, public.meal_request_view,
  public.staff_tickets, public.staff_ticket_events, public.place_view, public.admin_ticket_stats
  to authenticated;

revoke execute on function public.laundry_tick() from public, anon, authenticated;
revoke execute on function public.cleanup_expired() from public, anon, authenticated;

-- =====================================================================
-- STORAGE
--  ticket-photos        : özel. yol = {dormitory_id}/{user_id}/{dosya}
--  announcement-images  : herkese açık okuma, yalnızca personel yazar. yol = {dormitory_id}/{dosya}
--  post-images          : herkese açık okuma. yol = {user_id}/{dosya}
-- =====================================================================
insert into storage.buckets (id, name, public) values
  ('ticket-photos', 'ticket-photos', false),
  ('announcement-images', 'announcement-images', true),
  ('post-images', 'post-images', true)
on conflict (id) do nothing;

create policy "ticket photos: owner insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'ticket-photos'
    and (storage.foldername(name))[1] = my_dorm()::text
    and (storage.foldername(name))[2] = auth.uid()::text);
create policy "ticket photos: owner or dorm staff read" on storage.objects for select to authenticated
  using (bucket_id = 'ticket-photos' and (
    (storage.foldername(name))[2] = auth.uid()::text
    or is_admin()
    or (is_staff() and (storage.foldername(name))[1] = my_dorm()::text)));

create policy "announcement images: staff write" on storage.objects for insert to authenticated
  with check (bucket_id = 'announcement-images'
    and (is_admin() or (is_staff() and (storage.foldername(name))[1] = my_dorm()::text)));
create policy "announcement images: staff delete" on storage.objects for delete to authenticated
  using (bucket_id = 'announcement-images'
    and (is_admin() or (is_staff() and (storage.foldername(name))[1] = my_dorm()::text)));
create policy "announcement images: public read" on storage.objects for select
  using (bucket_id = 'announcement-images');

create policy "post images: owner insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'post-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "post images: owner delete" on storage.objects for delete to authenticated
  using (bucket_id = 'post-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "post images: public read" on storage.objects for select
  using (bucket_id = 'post-images');

-- =====================================================================
-- REALTIME (canlı çamaşırhane, sohbet, bildirim, ilan akışı)
-- =====================================================================
alter publication supabase_realtime add table
  public.laundry_machines, public.messages, public.notifications,
  public.community_posts, public.announcements, public.meal_comments,
  public.forum_topics, public.forum_comments, public.mezat_items;

-- =====================================================================
-- ZAMANLANMIŞ GÖREVLER (Supabase > Database > Extensions'dan pg_cron etkin olmalı)
-- =====================================================================
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('laundry_tick', '* * * * *', 'select public.laundry_tick()');
    perform cron.schedule('cleanup_expired', '*/15 * * * *', 'select public.cleanup_expired()');
  end if;
end $$;


-- >>> DOSYA: seed.sql <<<
-- =====================================================================
-- cepteYURT — Malatya Yurt Öğrencileri Mobil Platformu
-- Başlangıç / Örnek Verisi (7 Yurt: 3 Kız, 4 Erkek)
-- =====================================================================

insert into public.dormitories (id, name, dorm_type, address, district, postal_code, lat, lng, phone, nearest_stop, laundry_machine_count) values
  ('00000000-0000-0000-0000-000000000001', 'Eşref Bitlis Kız Öğrenci Yurdu',      'kiz',   'Bulgurlu Mah. Cuma Sok. No: 12-14',                                          'Battalgazi', '44210', 38.3455, 38.4162, '0422 502 09 94', 'Maksan / Bulgurlu Durağı (Trambüs & 17B)', 17),
  ('00000000-0000-0000-0000-000000000002', 'Malatya Kız Öğrenci Yurdu',           'kiz',   'Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7',                        'Battalgazi', '44210', 38.3349, 38.4308, '0422 341 05 08', 'Diş Hekimliği / Rektörlük Durağı',         15),
  ('00000000-0000-0000-0000-000000000003', 'Gözde Kız Öğrenci Yurdu',             'kiz',   'Orduzu Mah. Kanyon Cad. Beydağı Öğrenci Yurdu Müdürlüğü Blok No: 17/1',     'Battalgazi', '44210', 38.3506, 38.3686, null,             'Seyrantepe / Beydağı Durağı',               14),
  ('00000000-0000-0000-0000-000000000004', 'İlhan Akıncı Kız Öğrenci Yurdu',      'kiz',   'Üniversite Mah. Elazığ Bulvarı No: 5 (Kampüs Doğu)',                         'Battalgazi', '44210', 38.3295, 38.4502, '0422 503 00 71', 'BESYO / Yonca Kavşak Durağı',               17),
  ('00000000-0000-0000-0000-000000000005', 'Beydağı A Blok Erkek Öğrenci Yurdu',  'erkek', 'Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (A Blok)',                  'Battalgazi', '44210', 38.3494, 38.3665, '0422 371 16 71', 'Seyrantepe / Malatya Anadolu Lisesi Durağı',17),
  ('00000000-0000-0000-0000-000000000006', 'Beydağı B Blok Erkek Öğrenci Yurdu',  'erkek', 'Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (B Blok)',                  'Battalgazi', '44210', 38.3495, 38.3677, '0422 371 16 71', 'Seyrantepe / Elazığ Yolu Durağı',           17),
  ('00000000-0000-0000-0000-000000000007', 'Battalgazi Erkek Öğrenci Yurdu',      'erkek', 'Bulgurlu Mah. Elazığ Bulvarı No: 83/5',                                      'Battalgazi', '44210', 38.3476, 38.4052, '0422 311 11 45', 'Battalgazi Erkek Yurdu Durağı',             17),
  ('00000000-0000-0000-0000-000000000008', 'TÜGVA Erkek Öğrenci Yurdu',           'erkek', 'Orduzu Mah. Yıkılhan Sok. No: 7/A (15 Temmuz Okçular Tepesi)',               'Battalgazi', '44210', 38.35157, 38.36439, '0552 859 00 14', 'Seyrantepe / Orduzu Durağı',               14),
  ('00000000-0000-0000-0000-000000000009', 'Ayşe Kurel Erkek Öğrenci Yurdu',      'erkek', 'Üniversite Mah. Karbeyaz Sok. No: 101',                                      'Battalgazi', '44210', 38.3367,  38.4222,  '0422 341 19 38', 'Üniversite / Karbeyaz Sok. Durağı',        12),
  ('00000000-0000-0000-0000-000000000010', 'Sultanlar Sarayı Kız Öğrenci Yurdu',  'kiz',   'Göztepe Mah. Fevzi Çakmak Cad. No: 1/1',                                     'Battalgazi', '44210', 38.355708,38.334330,'0422 311 09 09', 'Göztepe / Fevzi Çakmak Cad. Durağı',       14)
on conflict (id) do update set
  name = excluded.name,
  dorm_type = excluded.dorm_type,
  address = excluded.address,
  district = excluded.district,
  postal_code = excluded.postal_code,
  lat = excluded.lat,
  lng = excluded.lng,
  phone = excluded.phone,
  nearest_stop = excluded.nearest_stop,
  laundry_machine_count = excluded.laundry_machine_count;

insert into public.dorm_blocks (dormitory_id, name)
select d.id, b from public.dormitories d, unnest(array['A Blok', 'B Blok', 'C Blok']) b
on conflict do nothing;

insert into public.canteen_items (dormitory_id, category, name, price, sort_order) values
  (null, 'Ekstra Ana Yemekler',      'Tavuk Döner (Porsiyon)',   110, 1),
  (null, 'Ekstra Ana Yemekler',      'Izgara Köfte Ekmek',        95, 2),
  (null, 'Ekstra Ana Yemekler',      'Soslu Makarna',             60, 3),
  (null, 'Tost & Sandviç',           'Kaşarlı Tost',              45, 1),
  (null, 'Tost & Sandviç',           'Karışık Bazlama Tost',      65, 2),
  (null, 'Sıcak / Soğuk İçecekler',  'Demleme Çay',               10, 1),
  (null, 'Sıcak / Soğuk İçecekler',  'Türk Kahvesi / Filtre',     35, 2),
  (null, 'Sıcak / Soğuk İçecekler',  'Soğuk İçecek (Kutu)',       30, 3),
  (null, 'Atıştırmalıklar',          'Gofret / Bisküvi',          15, 1),
  (null, 'Atıştırmalıklar',          'Kayısılı Bar & Kuruyemiş',  30, 2);

-- Ulaşım ve Ring Hatları
insert into public.transport_routes (id, dormitory_id, name, route_kind, direction, stop_name) values
  ('00000000-0000-0000-0000-000000000101', null, 'Kampüs İçi Ücretsiz Ring',                      'ring', 'Yurtlar Bölgesi → Mühendislik → Tıp Fakültesi → Kütüphane', 'Yurtlar Önü Ana Durak'),
  ('00000000-0000-0000-0000-000000000102', null, 'Trambüs (100. Yıl – MAŞTİ – Üniversite)',       'tram', 'Üniversite ↔ Merkez (Soykan) ↔ MAŞTİ Otogar',               'Üniversite Trambüs İstasyonu'),
  ('00000000-0000-0000-0000-000000000103', null, '17B Belediye Otobüsü (Fahri Kayahan – Kampüs)', 'bus',  'Yeşilyurt / Fahri Kayahan ↔ Merkez ↔ Kampüs Yurtlar',       'Kampüs Doğu Durağı')
on conflict (id) do nothing;

insert into public.transport_departures (route_id, day_kind, departure_time)
select '00000000-0000-0000-0000-000000000101'::uuid, 'weekday'::day_type, t::time
from unnest(array['07:45','08:00','08:15','08:30','09:00','10:00','12:00','13:30','15:00','17:00','18:30','21:00']) t;

insert into public.transport_departures (route_id, day_kind, departure_time)
select '00000000-0000-0000-0000-000000000102'::uuid, 'weekday'::day_type, t::time
from unnest(array['07:00','07:30','08:00','08:30','09:00','10:00','12:00','14:00','16:00','17:30','19:00','21:30','22:30']) t;

-- Örnek Malatya Mekan Önerileri
insert into public.places (name, tags, description, address, lat, lng, transport_note, student_discount) values
  ('Kanalboyu Kitap & Kahve Evi', array['sessiz_ders','sosyal'], 'Üst katı tamamen sessiz çalışma alanı, her masada priz ve hızlı Wi-Fi var.', 'Kanalboyu Cad. Merkez / Malatya', 38.3485, 38.3180, 'Trambüs ile Merkez durağında inip 5 dk yürüyüş', true),
  ('Kampüs Ev Yemekleri Lokantası', array['uygun_yemek'], '3 çeşit sulu yemek + ayran öğrenciye özel indirimli.', 'Üniversite Mah. Kampüs Karşısı', 38.3380, 38.4260, 'Yurttan yürüyerek 10 dk veya 17B otobüsü', true),
  ('7/24 Vize-Final Çalışma Kafe', array['sessiz_ders','gece_acik'], 'Sınav dönemlerinde sabaha kadar açık, çay ikramı var.', 'Fahri Kayahan Blv. Yeşilyurt / Malatya', 38.3401, 38.2910, '17B otobüsü doğrudan önünden geçiyor', false);

-- Varsayılan GSB Wi-Fi ağı kuralı (ilk öğrenci kaydı kontrolü)
insert into public.gsb_network_rules (id, dormitory_id, ssid_patterns, allowed_cidrs, is_active) values
  (
    '00000000-0000-0000-0000-000000000201',
    null,
    array['GSBWIFI', 'GSB-WIFI', 'GSB_WIFI', 'GSB', 'KYKWIFI', 'KYK-WIFI', 'KYK_WIFI'],
    '{}'::cidr[],
    true
  )
on conflict (id) do nothing;

-- İlk sistem yöneticisi ve yurt memuru daveti örnekleri:
-- insert into public.staff_invites (email, username, role, full_name)
-- values ('yonetici@cepteyurt.gov.tr', 'yonetici', 'admin', 'Sistem Yöneticisi');
-- insert into public.staff_invites (email, username, role, dormitory_id, full_name)
-- values ('memur.ilhanakinci@kyk.gov.tr', 'memur.ilhanakinci', 'staff', '00000000-0000-0000-0000-000000000004', 'Yurt Memuru');


-- >>> DOSYA: december_2026_meals.sql <<<
-- =====================================================================
-- cepteYURT — Aralık 2026 Yurt Yemek Menüsü (1.12.2026 – 31.12.2026)
-- 7 aktif yurdun tamamına 31 gün × 2 öğün = 62 kayıt/yurt (toplam 434) yükler.
-- Tekrar çalıştırıldığında mevcut kayıtları günceller (idempotent).
-- =====================================================================

with raw_menu (meal_date, kind, items) as (
  values
    -- 1. Hafta (1 Aralık – 6 Aralık)
    ('2026-12-01'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Sosis Kızartma', 'Dereotlu Poğaça', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-01'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Ayran Aşı Ç.', 'Tavuk Baget / Çiğköfte Dürüm', 'Köri Soslu Makarna', 'Salata']),
    ('2026-12-02'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Simit', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-02'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Domates Ç.', 'Et Tantuni / Tavuk Tantuni / Patatesli Köfte', 'Salçalı Makarna', 'Ayran', 'Turşu']),
    ('2026-12-03'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Mevsim Sebzeleri Söğüş', 'Milföy Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-03'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Sebze Ç.', 'Lahmacun / Tavuk Pide / Lahana Yaprak Sarma', 'Mantı', 'Salata']),
    ('2026-12-04'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Karışık Pizza', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-04'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Köz Patlıcan Ç.', 'Et Fajita / Tavuk Fajita / Karnabahar Graten', 'Şehriyeli Bulgur Pilavı', 'Patates Salatası']),
    ('2026-12-05'::date, 'kahvalti'::meal_kind, array['Peynirli Omlet', 'Karışık Kızartma', 'Pişi (3 adet)', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-05'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Klasik Ç.', 'Etli Nohut / Kıymalı Yumurta', 'Pirinç Pilavı', 'Cevizli Baklava']),
    ('2026-12-06'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-06'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / ...', 'Piliç Topkapı / Sebzeli ...', 'Bulgur Pilavı', 'Browni']),

    -- 2. Hafta (7 Aralık – 13 Aralık)
    ('2026-12-07'::date, 'kahvalti'::meal_kind, array['Sade Omlet', 'Patates Salatası', 'Zeytinli/Peynirli Açma', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-07'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Havuç Ç.', 'Orman Kebabı / Tavuk Sote / Bezelye veya Barbunya', 'Pirinç Pilavı', 'Mercimek Köfte']),
    ('2026-12-08'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Pankek + Bal-Tereyağ', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-08'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Sebze Ç.', 'Tavuk Tantuni / Çiğköfte Dürüm', 'Salçalı Makarna', 'Haydari']),
    ('2026-12-09'::date, 'kahvalti'::meal_kind, array['Menemen', 'Patates Kızartması', 'Milföy Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-09'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Tarhana Ç.', 'Taş Kebabı / Tavuk Şiş / Sebzeli Karışık Kızartma', 'Bulgur Pilavı', 'Turşu']),
    ('2026-12-10'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Salçalı Sosis', 'Sade Poğaça', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-10'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Düğün Ç.', 'Tavuk Baget / Biber Dolma', 'Yoğurtlu Makarna', 'Salata']),
    ('2026-12-11'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Haşlanmış Yumurtalı Patates Salatası', 'Simit', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-11'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Domates Ç.', 'Et Burger / Tavuk Burger / Peynirli Kaşarlı Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu']),
    ('2026-12-12'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Krem Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-12'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Sebze Ç.', 'Tavuk Sote / Kaşarlı Sebzeli Pizza', 'Köri Soslu Makarna', 'Salata']),
    ('2026-12-13'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Patates Kızartması', 'Milföy Börek', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-13'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Tarhana ...', 'Etli Kuru Fasulye / ...', 'Pirinç Pilavı', 'Yoğurt']),

    -- 3. Hafta (14 Aralık – 20 Aralık)
    ('2026-12-14'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Sade Poğaça + Reçel', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-14'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Şehriye Ç.', 'Tavuk Tantuni / Çiğköfte Dürüm', 'Salçalı Makarna', 'Ayran']),
    ('2026-12-15'::date, 'kahvalti'::meal_kind, array['Sade Omlet', 'Patates Kızartması', 'Karışık Pizza', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-15'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Mısır Ç.', 'Lahmacun / Tavuk Izgara / Lahana Yaprak Sarma', 'Mantı', 'Salata']),
    ('2026-12-16'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Sosis Kızartma', 'Simit', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-16'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Tarhana Ç.', 'Sebzeli Tavuk / Tavuk Tantuni / Karışık Kızartma', 'Salçalı Makarna', 'Ayran']),
    ('2026-12-17'::date, 'kahvalti'::meal_kind, array['Peynirli Omlet', 'Patates Salatası', 'Karışık Pizza', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-17'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Köz Patlıcan Ç.', 'Etli Nohut / Kıymalı Yumurta', 'Pirinç Pilavı', 'Cevizli Kadayıf', 'Turşu']),
    ('2026-12-18'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Karışık Kızartma', 'Dereotlu Poğaça', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-18'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Sebze Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Peynirli Pide', 'Yoğurtlu Makarna', 'Ayran']),
    ('2026-12-19'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-19'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Domates Ç.', 'Köri Soslu Tavuk / Kaşarlı Sebzeli Pizza', 'Patates Kızartması', 'Ayran']),
    ('2026-12-20'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Pişi + Domates Salatalık', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-20'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Yüksük Ç.', 'Malatya Tava / Tavuk ...', 'Şehriyeli Bulgur ...', 'Ayran']),

    -- 4. Hafta (21 Aralık – 27 Aralık)
    ('2026-12-21'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Salçalı Sosis', 'Zeytinli/Peynirli Açma', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-21'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Düğün Ç.', 'Izgara Tavuk / Sebzeli Güveç', 'Pirinç Pilavı', 'Meyveli Yaş Pasta']),
    ('2026-12-22'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Sade Kek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-22'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Sebze Ç.', 'Et Tantuni / Tavuk Tantuni / Karışık Dolma', 'Salçalı Makarna', 'Ayran']),
    ('2026-12-23'::date, 'kahvalti'::meal_kind, array['Menemen', 'Yöresel Sıcak Ürün', 'Simit', 'Krem Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-23'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Şehriye Ç.', 'Sebzeli Tavuk / Patatesli Köfte', 'Köri Soslu Makarna', 'Mercimek Köfte']),
    ('2026-12-24'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta + Domates Salatalık', 'Tahin Pekmez', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-24'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Köz Patlıcan Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Sebzeli Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu']),
    ('2026-12-25'::date, 'kahvalti'::meal_kind, array['Sade Omlet', 'Sosis Kızartma', 'Pankek + Sürülebilir Çikolata', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-25'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Yeşil Mercimek Erişte Ç.', 'Tavuk Fajita / Çiğköfte Dürüm', 'Salçalı Makarna', 'Yoğurtlu Semizotu']),
    ('2026-12-26'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Sade Poğaça + Bal Tereyağ', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-26'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Domates Ç.', 'Etli Kuru Fasulye / Karışık Kızartma', 'Pirinç Pilavı', 'Haydari']),
    ('2026-12-27'::date, 'kahvalti'::meal_kind, array['Peynirli Omlet', 'Patates Kızartması', 'Milföy Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-27'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç.', 'Orman Kebabı / Tavuk ...', 'Bulgur Pilavı', 'Revani']),

    -- 5. Hafta (28 Aralık – 31 Aralık)
    ('2026-12-28'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Sosis Kızartma', 'Dereotlu Poğaça', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-28'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Tarhana Ç.', 'Etli Nohut / Sebzeli Güveç', 'Pirinç Pilavı', 'Cevizli Baklava', 'Turşu']),
    ('2026-12-29'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Patates Kızartması', 'Pişi + Reçel', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-29'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Yüksük Ç.', 'Et Sote / Tavuk Baget / D. Soslu Karışık Kızartma', 'Bulgur Pilavı', 'Sütlü İrmik Tatlısı']),
    ('2026-12-30'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Karışık Pizza', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-30'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Mısır Ç.', 'Tavuk Tantuni / Karışık Dolma', 'Yoğurtlu Makarna', 'Salata']),
    ('2026-12-31'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Patates Kızartması', 'Peynirli/Ispanaklı Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-31'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Düğün Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Peynirli Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu'])
)
insert into public.meals (dormitory_id, meal_date, kind, items)
select d.id, r.meal_date, r.kind, r.items
from public.dormitories d
cross join raw_menu r
where d.is_active = true
on conflict (dormitory_id, meal_date, kind) do update
  set items = excluded.items;


