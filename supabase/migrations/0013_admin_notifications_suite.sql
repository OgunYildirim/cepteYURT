-- =====================================================================
-- 0013: Admin Tarafı Bildirim Sistemi (Şikayetler, eFootball İtiraz, Talepler)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Topluluk Şikayeti (reports) -> Admin hesaplarına anında push (type = 'admin_report')
-- ---------------------------------------------------------------------
create or replace function public.trg_notify_admin_report()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin record;
  v_target_label text;
begin
  v_target_label := case new.target_type
    when 'forum_topic' then 'Forum Başlığı'
    when 'forum_comment' then 'Forum Yorumu'
    when 'mezat_item' then 'Mezat İlanı'
    when 'meal_comment' then 'Yemek Yorumu'
    when 'user' then 'Kullanıcı / Sohbet'
    else coalesce(new.target_type, 'İçerik')
  end;

  for v_admin in
    select id
    from public.profiles
    where role = 'admin'
      and not is_blocked
      and id <> new.reporter_id
  loop
    perform public.notify(
      v_admin.id,
      'admin_report',
      'Yeni Şikayet: ' || v_target_label,
      left(coalesce(nullif(trim(new.reason), ''), 'Detayları admin panelinden inceleyin.'), 140),
      jsonb_build_object(
        'report_id', new.id,
        'target_type', new.target_type,
        'target_id', new.target_id
      )
    );
  end loop;

  return new;
end;
$$;

drop trigger if exists notify_admin_report_trg on public.reports;
create trigger notify_admin_report_trg
  after insert on public.reports
  for each row
  execute function public.trg_notify_admin_report();

-- ---------------------------------------------------------------------
-- 2. Öğrenci Şikayet Talepleri (tickets.kind = 'sikayet') -> Adminlere push
--    (Normal arıza talepleri sadece ilgili yurdun personeline gider)
-- ---------------------------------------------------------------------
create or replace function public.trg_notify_admin_complaint_ticket()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin record;
begin
  if new.kind <> 'sikayet' then
    return new;
  end if;

  for v_admin in
    select id
    from public.profiles
    where role = 'admin'
      and not is_blocked
      and id <> new.user_id
  loop
    perform public.notify(
      v_admin.id,
      'staff_ticket',
      'Yeni Öğrenci Şikayeti',
      coalesce(nullif(trim(new.category), ''), 'Genel') || ': ' || left(coalesce(new.description, ''), 110),
      jsonb_build_object('ticket_id', new.id, 'dormitory_id', new.dormitory_id)
    );
  end loop;

  return new;
end;
$$;

drop trigger if exists notify_admin_complaint_ticket_trg on public.tickets;
create trigger notify_admin_complaint_ticket_trg
  after insert on public.tickets
  for each row
  execute function public.trg_notify_admin_complaint_ticket();

-- ---------------------------------------------------------------------
-- 3. eFootball / Yarışma Admin Bildirim RPC'si (İtiraz, Şikayet, Kontenjan Dolumu)
-- ---------------------------------------------------------------------
create or replace function public.notify_admins_event(
  p_type text,
  p_title text,
  p_body text default null,
  p_data jsonb default '{}'::jsonb
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_admin record;
  v_sent integer := 0;
begin
  if v_uid is null then
    return 0;
  end if;

  if exists (select 1 from public.profiles where id = v_uid and is_blocked) then
    return 0;
  end if;

  for v_admin in
    select id
    from public.profiles
    where role = 'admin'
      and not is_blocked
      and id <> v_uid
  loop
    perform public.notify(
      v_admin.id,
      coalesce(nullif(trim(p_type), ''), 'admin_report'),
      p_title,
      p_body,
      coalesce(p_data, '{}'::jsonb)
    );
    v_sent := v_sent + 1;
  end loop;

  return v_sent;
end;
$$;

grant execute on function public.notify_admins_event(text, text, text, jsonb) to authenticated;
