-- =====================================================================
-- 0019: Liyakat Puanı (Güven Skoru) Geçmişi, Admin Kontrolü & Geri Alma
-- =====================================================================

create table if not exists public.trust_score_logs (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  admin_id    uuid references public.profiles(id) on delete set null,
  delta       integer not null check (delta <> 0),
  old_score   integer not null check (old_score between 0 and 100),
  new_score   integer not null check (new_score between 0 and 100),
  reason      text not null check (char_length(trim(reason)) >= 3),
  source_type text not null default 'manual',
  source_id   text,
  reverted    boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists trust_score_logs_user_idx
  on public.trust_score_logs (user_id, created_at desc);

alter table public.trust_score_logs enable row level security;

drop policy if exists trust_score_logs_read on public.trust_score_logs;
create policy trust_score_logs_read on public.trust_score_logs
  for select to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());

drop policy if exists trust_score_logs_admin_write on public.trust_score_logs;
create policy trust_score_logs_admin_write on public.trust_score_logs
  for all to authenticated
  using (public.is_admin())
  with check (public.is_admin());

create or replace function public.admin_adjust_trust_score(
  p_user_id     uuid,
  p_delta       integer,
  p_reason      text,
  p_source_type text default 'manual',
  p_source_id   text default null
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old integer;
  v_new integer;
  v_clean_reason text;
begin
  if not public.is_admin() then
    raise exception 'Yetkisiz işlem';
  end if;

  if p_delta = 0 then
    raise exception 'Puan değişimi sıfır olamaz';
  end if;

  v_clean_reason := trim(coalesce(p_reason, ''));
  if char_length(v_clean_reason) < 3 then
    raise exception 'Lütfen en az 3 karakterlik sebep girin';
  end if;

  select trust_score into v_old
  from public.profiles
  where id = p_user_id
  for update;

  if not found then
    raise exception 'Kullanıcı bulunamadı';
  end if;

  v_new := greatest(0, least(100, v_old + p_delta));

  update public.profiles
  set trust_score = v_new
  where id = p_user_id;

  insert into public.trust_score_logs (
    user_id, admin_id, delta, old_score, new_score, reason, source_type, source_id
  ) values (
    p_user_id, auth.uid(), p_delta, v_old, v_new, v_clean_reason, coalesce(nullif(trim(p_source_type), ''), 'manual'), p_source_id
  );

  if v_new > v_old then
    insert into public.notifications (user_id, type, title, body, data)
    values (
      p_user_id,
      'trust_score',
      'Güven Skoru Güncellendi',
      'Güven skorun ' || v_new || '/100 seviyesine yükseltildi. Sebep: ' || v_clean_reason,
      jsonb_build_object('trust_score', v_new)
    );
  end if;

  return v_new;
end;
$$;

create or replace function public.admin_revert_trust_score_log(p_log_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_log record;
begin
  if not public.is_admin() then
    raise exception 'Yetkisiz işlem';
  end if;

  select * into v_log
  from public.trust_score_logs
  where id = p_log_id
  for update;

  if not found then
    raise exception 'Kayıt bulunamadı';
  end if;

  if v_log.reverted then
    raise exception 'Bu işlem zaten geri alındı';
  end if;

  update public.trust_score_logs
  set reverted = true
  where id = p_log_id;

  return public.admin_adjust_trust_score(
    v_log.user_id,
    -v_log.delta,
    'Hata düzeltme / Geri alma: ' || v_log.reason,
    'revert',
    p_log_id::text
  );
end;
$$;
