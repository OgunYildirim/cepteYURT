-- =====================================================================
-- cepteYURT: Canlı Ödüllü Yarışma Odası & Ön Kayıt Tabloları
-- =====================================================================

create table if not exists public.competitions (
  id                text primary key,
  code_prefix       text not null default 'KHT',
  title             text not null,
  subtitle          text not null default '3 haftalık dönemin aktif etkinlik odası',
  is_free           boolean not null default true,
  requires_gamertag boolean not null default false,
  gamertag_label    text not null default 'Oyun Kullanıcı Adı',
  gamertag_hint     text not null default '',
  date_label        text not null default 'Yakında',
  time_label        text not null default '21:00',
  format_label      text not null default 'Canlı • 20 Saniye Tur',
  entry_fee_label   text not null default 'Ücretsiz',
  prize_summary     text not null default '1. 1.000 ₺  •  2. 500 ₺  •  3. 250 ₺',
  max_participants  integer not null default 100,
  iban              text not null default '',
  iban_holder       text not null default 'cepteYURT Etkinlik Koordinasyon',
  room_code         text not null default '',
  room_code_visible boolean not null default false,
  rules             text[] not null default '{}',
  is_active         boolean not null default true,
  updated_at        timestamptz not null default now()
);

create table if not exists public.competition_entries (
  id              text primary key,
  competition_id  text not null references public.competitions(id) on delete cascade,
  user_id         text not null,
  user_name       text not null,
  gamer_tag       text not null default '',
  code            text not null,
  method          text not null default 'iban' check (method in ('iban', 'cash')),
  status          text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  marked_paid     boolean not null default false,
  created_at      timestamptz not null default now(),
  unique (competition_id, user_id)
);

alter table public.competitions enable row level security;
alter table public.competition_entries enable row level security;

create policy "competitions_read_all" on public.competitions
  for select using (true);

create policy "competitions_write_admin" on public.competitions
  for all using (public.is_admin() or public.is_staff())
  with check (public.is_admin() or public.is_staff());

create policy "entries_read_own_or_admin" on public.competition_entries
  for select using (auth.uid()::text = user_id or public.is_admin() or public.is_staff());

create policy "entries_insert_student" on public.competition_entries
  for insert with check (auth.uid()::text = user_id);

create policy "entries_update_own_or_admin" on public.competition_entries
  for update using (auth.uid()::text = user_id or public.is_admin() or public.is_staff());

create policy "entries_delete_own_or_admin" on public.competition_entries
  for delete using (auth.uid()::text = user_id or public.is_admin() or public.is_staff());
