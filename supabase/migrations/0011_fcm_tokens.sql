-- =====================================================================
-- 0011: Gerçek Uzaktan Bildirim (FCM) Token Tablosu ve RPC'ler
-- =====================================================================

create table if not exists public.user_fcm_tokens (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  token       text not null unique,
  platform    text not null default 'android' check (platform in ('android', 'ios', 'web')),
  updated_at  timestamptz not null default now()
);

create index if not exists user_fcm_tokens_user_idx
  on public.user_fcm_tokens (user_id);

alter table public.user_fcm_tokens enable row level security;

drop policy if exists user_fcm_tokens_select_own on public.user_fcm_tokens;
create policy user_fcm_tokens_select_own on public.user_fcm_tokens
  for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists user_fcm_tokens_insert_own on public.user_fcm_tokens;
create policy user_fcm_tokens_insert_own on public.user_fcm_tokens
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists user_fcm_tokens_update_own on public.user_fcm_tokens;
create policy user_fcm_tokens_update_own on public.user_fcm_tokens
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists user_fcm_tokens_delete_own on public.user_fcm_tokens;
create policy user_fcm_tokens_delete_own on public.user_fcm_tokens
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- Aynı cihazda başka kullanıcı giriş yaparsa token'ı güvenli şekilde yeni kullanıcıya devreder
create or replace function public.upsert_fcm_token(
  p_token text,
  p_platform text default 'android'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_platform text := case when p_platform in ('android', 'ios', 'web') then p_platform else 'android' end;
begin
  if v_uid is null or p_token is null or length(trim(p_token)) = 0 then
    return;
  end if;

  insert into public.user_fcm_tokens (user_id, token, platform, updated_at)
  values (v_uid, trim(p_token), v_platform, now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        updated_at = now();
end;
$$;

grant execute on function public.upsert_fcm_token(text, text) to authenticated;

create or replace function public.delete_fcm_token(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null or p_token is null or length(trim(p_token)) = 0 then
    return;
  end if;

  delete from public.user_fcm_tokens
  where token = trim(p_token)
    and user_id = v_uid;
end;
$$;

grant execute on function public.delete_fcm_token(text) to authenticated;
