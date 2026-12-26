-- eFootball Mobile Turnuvası: canlı Supabase durumu + Realtime senkronizasyonu.

create table if not exists public.efootball_tournaments (
  id text primary key,
  state jsonb not null,
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);

create index if not exists idx_efootball_tournaments_updated_at
  on public.efootball_tournaments (updated_at desc);

alter table public.efootball_tournaments enable row level security;

drop policy if exists efootball_tournaments_read on public.efootball_tournaments;
create policy efootball_tournaments_read
  on public.efootball_tournaments
  for select
  to authenticated
  using (true);

drop policy if exists efootball_tournaments_insert on public.efootball_tournaments;
create policy efootball_tournaments_insert
  on public.efootball_tournaments
  for insert
  to authenticated
  with check (
    (select auth.uid()) is not null
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and not p.is_blocked
    )
  );

drop policy if exists efootball_tournaments_update on public.efootball_tournaments;
create policy efootball_tournaments_update
  on public.efootball_tournaments
  for update
  to authenticated
  using (
    (select auth.uid()) is not null
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and not p.is_blocked
    )
  )
  with check (
    (select auth.uid()) is not null
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and not p.is_blocked
    )
  );

drop policy if exists efootball_tournaments_delete on public.efootball_tournaments;
create policy efootball_tournaments_delete
  on public.efootball_tournaments
  for delete
  to authenticated
  using (is_admin());

do $$
begin
  alter publication supabase_realtime add table public.efootball_tournaments;
exception
  when duplicate_object then null;
end $$;
