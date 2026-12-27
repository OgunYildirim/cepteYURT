-- =====================================================================
-- 0015: Yurt Değişikliği Talepleri (Aynı Cinsiyet Kuralı + Admin Onayı)
-- =====================================================================

create table if not exists public.dorm_change_requests (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references public.profiles(id) on delete cascade,
  current_dorm_id   uuid references public.dormitories(id) on delete set null,
  requested_dorm_id uuid not null references public.dormitories(id) on delete cascade,
  reason            text not null check (char_length(trim(reason)) between 5 and 500),
  status            text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  admin_note        text,
  created_at        timestamptz not null default now(),
  resolved_at       timestamptz,
  resolved_by       uuid references public.profiles(id) on delete set null
);

create index if not exists dorm_change_requests_status_idx
  on public.dorm_change_requests (status, created_at desc);

create index if not exists dorm_change_requests_user_idx
  on public.dorm_change_requests (user_id, created_at desc);

alter table public.dorm_change_requests enable row level security;

drop policy if exists dorm_change_read on public.dorm_change_requests;
create policy dorm_change_read on public.dorm_change_requests
  for select to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());

drop policy if exists dorm_change_insert on public.dorm_change_requests;
create policy dorm_change_insert on public.dorm_change_requests
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and not exists (
      select 1
      from public.dorm_change_requests r
      where r.user_id = (select auth.uid())
        and r.status = 'pending'
    )
    and exists (
      select 1
      from public.profiles p
      join public.dormitories cd on cd.id = p.dormitory_id
      join public.dormitories rd on rd.id = requested_dorm_id
      where p.id = (select auth.uid())
        and rd.id <> p.dormitory_id
        and cd.dorm_type = rd.dorm_type
    )
  );

drop policy if exists dorm_change_update_admin on public.dorm_change_requests;
create policy dorm_change_update_admin on public.dorm_change_requests
  for update to authenticated
  using (public.is_admin());

-- Öğrenci yeni yurt değişikliği talebi oluşturduğunda Adminlere anında push gönder
create or replace function public.trg_notify_admin_dorm_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_student_name text;
  v_cur_name text;
  v_req_name text;
  v_admin record;
begin
  select coalesce(nullif(trim(full_name), ''), 'Öğrenci') into v_student_name
  from public.profiles
  where id = new.user_id;

  select name into v_cur_name from public.dormitories where id = new.current_dorm_id;
  select name into v_req_name from public.dormitories where id = new.requested_dorm_id;

  for v_admin in
    select id
    from public.profiles
    where role = 'admin'
      and not is_blocked
      and id <> new.user_id
  loop
    perform public.notify(
      v_admin.id,
      'admin_report',
      'Yeni Yurt Değişikliği Talebi',
      v_student_name || ': ' || coalesce(v_cur_name, 'Mevcut Yurt') || ' → ' || coalesce(v_req_name, 'Yeni Yurt'),
      jsonb_build_object('request_id', new.id, 'user_id', new.user_id)
    );
  end loop;

  return new;
end;
$$;

drop trigger if exists notify_admin_dorm_change_trg on public.dorm_change_requests;
create trigger notify_admin_dorm_change_trg
  after insert on public.dorm_change_requests
  for each row
  execute function public.trg_notify_admin_dorm_change();

-- Admin onay/red RPC'si (onaylanırsa öğrencinin dormitory_id'sini günceller ve bildirim atar)
create or replace function public.resolve_dorm_change_request(
  p_request_id uuid,
  p_approve boolean,
  p_admin_note text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req record;
  v_cur_type text;
  v_req_type text;
  v_req_name text;
begin
  if not public.is_admin() then
    raise exception 'Yetkisiz işlem';
  end if;

  select * into v_req
  from public.dorm_change_requests
  where id = p_request_id;

  if v_req.id is null then
    raise exception 'Talep bulunamadı';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'Bu talep zaten sonuçlandırılmış';
  end if;

  select name, dorm_type::text into v_req_name, v_req_type
  from public.dormitories
  where id = v_req.requested_dorm_id;

  if p_approve then
    select d.dorm_type::text into v_cur_type
    from public.profiles p
    left join public.dormitories d on d.id = p.dormitory_id
    where p.id = v_req.user_id;

    if v_cur_type is not null and v_req_type is not null and v_cur_type <> v_req_type then
      raise exception 'Erkek ve kız yurtları arasında geçiş yapılamaz';
    end if;

    update public.profiles
    set dormitory_id = v_req.requested_dorm_id,
        block_id = null
    where id = v_req.user_id;
  end if;

  update public.dorm_change_requests
  set status = case when p_approve then 'approved' else 'rejected' end,
      admin_note = nullif(trim(coalesce(p_admin_note, '')), ''),
      resolved_at = now(),
      resolved_by = auth.uid()
  where id = p_request_id;

  perform public.notify(
    v_req.user_id,
    'admin_reply',
    case when p_approve then 'Yurt Değişikliği Talebin Onaylandı' else 'Yurt Değişikliği Talebin Reddedildi' end,
    case
      when p_approve then 'Yeni yurdun: ' || coalesce(v_req_name, 'Güncellendi')
      else coalesce(nullif(trim(coalesce(p_admin_note, '')), ''), 'Talebin yönetici tarafından uygun görülmedi.')
    end,
    jsonb_build_object('request_id', p_request_id, 'approved', p_approve)
  );
end;
$$;

grant execute on function public.resolve_dorm_change_request(uuid, boolean, text) to authenticated;
