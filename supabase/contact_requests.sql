-- =====================================================================
-- cepteYURT: İletişim & Gelen Talepler Tablosu
-- =====================================================================

create table if not exists public.contact_requests (
  id           text primary key,
  user_id      text not null,
  user_name    text not null,
  dorm_name    text not null default '',
  channel      text not null default 'form' check (channel in ('form', 'email')),
  subject      text not null,
  message      text not null,
  contact_info text not null default '',
  status       text not null default 'open' check (status in ('open', 'resolved')),
  created_at   timestamptz not null default now()
);

alter table public.contact_requests enable row level security;

create policy "contact_insert_auth" on public.contact_requests
  for insert with check (auth.uid()::text = user_id);

create policy "contact_read_own_or_admin" on public.contact_requests
  for select using (auth.uid()::text = user_id or public.is_admin());

create policy "contact_update_admin" on public.contact_requests
  for update using (public.is_admin());
