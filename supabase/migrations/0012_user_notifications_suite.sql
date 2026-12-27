-- =====================================================================
-- 0012: Kullanıcı Tarafı Bildirim Sistemi (Sohbet, Forum, Yemek, Yarışma, Güven Skoru)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Yeni Sohbet Mesajı -> alıcı üyelere push (type = 'message')
-- ---------------------------------------------------------------------
create or replace function public.trg_notify_new_message()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_conv_title text;
  v_sender_name text;
  v_member record;
begin
  select nullif(trim(title), '') into v_conv_title
  from public.conversations
  where id = new.conversation_id;

  select coalesce(nullif(trim(full_name), ''), 'Yeni Mesaj') into v_sender_name
  from public.profiles
  where id = new.sender_id;

  for v_member in
    select user_id
    from public.conversation_members
    where conversation_id = new.conversation_id
      and user_id <> new.sender_id
  loop
    perform public.notify(
      v_member.user_id,
      'message',
      coalesce(v_conv_title, v_sender_name),
      v_sender_name || ': ' || left(new.body, 120),
      jsonb_build_object(
        'conversation_id', new.conversation_id,
        'message_id', new.id
      )
    );
  end loop;

  return new;
end;
$$;

drop trigger if exists notify_new_message_trg on public.messages;
create trigger notify_new_message_trg
  after insert on public.messages
  for each row
  execute function public.trg_notify_new_message();

-- ---------------------------------------------------------------------
-- 2. Forum Yorumu -> konu sahibine / yanıtlanan yorum sahibine (type = 'forum')
-- ---------------------------------------------------------------------
create or replace function public.trg_notify_forum_comment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_topic_owner uuid;
  v_topic_title text;
  v_parent_owner uuid;
begin
  select user_id, title into v_topic_owner, v_topic_title
  from public.forum_topics
  where id = new.topic_id;

  if v_topic_owner is not null and v_topic_owner <> new.user_id then
    perform public.notify(
      v_topic_owner,
      'forum',
      'Forumuna yeni yorum',
      coalesce(v_topic_title, 'Forum') || ': ' || left(new.body, 100),
      jsonb_build_object('topic_id', new.topic_id, 'comment_id', new.id)
    );
  end if;

  if new.parent_comment_id is not null then
    select user_id into v_parent_owner
    from public.forum_comments
    where id = new.parent_comment_id;

    if v_parent_owner is not null
       and v_parent_owner <> new.user_id
       and v_parent_owner <> coalesce(v_topic_owner, '00000000-0000-0000-0000-000000000000'::uuid) then
      perform public.notify(
        v_parent_owner,
        'forum',
        'Yorumuna yanıt geldi',
        left(new.body, 120),
        jsonb_build_object('topic_id', new.topic_id, 'comment_id', new.id)
      );
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists notify_forum_comment_trg on public.forum_comments;
create trigger notify_forum_comment_trg
  after insert on public.forum_comments
  for each row
  execute function public.trg_notify_forum_comment();

-- ---------------------------------------------------------------------
-- 3. Forum Yorum Beğenisi (tekil anti-spam bildirim) (type = 'forum')
-- ---------------------------------------------------------------------
create table if not exists public.forum_comment_likes (
  comment_id  uuid not null references public.forum_comments(id) on delete cascade,
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (comment_id, user_id)
);

create index if not exists forum_comment_likes_user_idx
  on public.forum_comment_likes (user_id);

alter table public.forum_comment_likes enable row level security;

drop policy if exists forum_comment_likes_read on public.forum_comment_likes;
create policy forum_comment_likes_read on public.forum_comment_likes
  for select to authenticated using (true);

drop policy if exists forum_comment_likes_insert on public.forum_comment_likes;
create policy forum_comment_likes_insert on public.forum_comment_likes
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists forum_comment_likes_delete on public.forum_comment_likes;
create policy forum_comment_likes_delete on public.forum_comment_likes
  for delete to authenticated
  using (user_id = (select auth.uid()));

create table if not exists public.forum_comment_like_notified (
  comment_id  uuid not null references public.forum_comments(id) on delete cascade,
  liker_id    uuid not null references public.profiles(id) on delete cascade,
  primary key (comment_id, liker_id)
);

alter table public.forum_comment_like_notified enable row level security;

create or replace function public.trg_notify_forum_comment_like()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_comment_owner uuid;
  v_topic_id uuid;
  v_comment_body text;
  v_inserted integer;
begin
  select user_id, topic_id, body
  into v_comment_owner, v_topic_id, v_comment_body
  from public.forum_comments
  where id = new.comment_id;

  if v_comment_owner is null or v_comment_owner = new.user_id then
    return new;
  end if;

  insert into public.forum_comment_like_notified (comment_id, liker_id)
  values (new.comment_id, new.user_id)
  on conflict do nothing;

  get diagnostics v_inserted = row_count;
  if v_inserted > 0 then
    perform public.notify(
      v_comment_owner,
      'forum',
      'Yorumun beğeni aldı',
      left(coalesce(v_comment_body, ''), 100),
      jsonb_build_object('topic_id', v_topic_id, 'comment_id', new.comment_id)
    );
  end if;

  return new;
end;
$$;

drop trigger if exists notify_forum_comment_like_trg on public.forum_comment_likes;
create trigger notify_forum_comment_like_trg
  after insert on public.forum_comment_likes
  for each row
  execute function public.trg_notify_forum_comment_like();

-- ---------------------------------------------------------------------
-- 4. Güven Skoru Düşüşü Bildirimi (type = 'trust')
-- ---------------------------------------------------------------------
alter table public.profiles
  add column if not exists trust_score integer not null default 100
  check (trust_score >= 0 and trust_score <= 100);

create or replace function public.trg_notify_trust_score_drop()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.trust_score < old.trust_score then
    perform public.notify(
      new.id,
      'trust',
      'Güven Skorun Güncellendi',
      'Güven skorun ' || new.trust_score || '/100 seviyesine düştü. Topluluk kurallarına uyulmadığında erişimin kısıtlanabilir.',
      jsonb_build_object('trust_score', new.trust_score)
    );
  end if;
  return new;
end;
$$;

drop trigger if exists notify_trust_score_drop_trg on public.profiles;
create trigger notify_trust_score_drop_trg
  after update of trust_score on public.profiles
  for each row
  execute function public.trg_notify_trust_score_drop();

-- ---------------------------------------------------------------------
-- 5. Yemek Menüsü Günlük Zamanlı Bildirimleri (07:15 Kahvaltı, 15:50 Akşam)
-- ---------------------------------------------------------------------
create or replace function public.send_daily_meal_notifications(p_kind meal_kind)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_today date := (now() at time zone 'Europe/Istanbul')::date;
  v_fallback_items text[];
  v_student record;
  v_items text[];
  v_title text;
  v_body text;
  v_count integer := 0;
begin
  select items into v_fallback_items
  from public.meals
  where meal_date = v_today
    and kind = p_kind
    and coalesce(array_length(items, 1), 0) > 0
  order by created_at asc
  limit 1;

  v_title := case p_kind
    when 'kahvalti' then 'Günaydın! Bugünkü Kahvaltı Menüsü'
    else 'Akşam Yemeği Menüsü Hazır'
  end;

  for v_student in
    select id, dormitory_id
    from public.profiles p
    where p.role = 'student'
      and not p.is_blocked
      and not exists (
        select 1
        from public.notifications n
        where n.user_id = p.id
          and n.type = 'meal'
          and n.data->>'meal_kind' = p_kind::text
          and n.data->>'meal_date' = v_today::text
      )
  loop
    v_items := null;
    if v_student.dormitory_id is not null then
      select items into v_items
      from public.meals
      where dormitory_id = v_student.dormitory_id
        and meal_date = v_today
        and kind = p_kind
        and coalesce(array_length(items, 1), 0) > 0
      limit 1;
    end if;

    v_items := coalesce(v_items, v_fallback_items);
    if v_items is null or coalesce(array_length(v_items, 1), 0) = 0 then
      continue;
    end if;

    v_body := left(array_to_string(v_items, ', '), 180);
    perform public.notify(
      v_student.id,
      'meal',
      v_title,
      v_body,
      jsonb_build_object('meal_kind', p_kind::text, 'meal_date', v_today::text)
    );
    v_count := v_count + 1;
  end loop;

  return v_count;
end;
$$;

revoke execute on function public.send_daily_meal_notifications(meal_kind) from public, anon, authenticated;

-- pg_cron yüklüyse Türkiye saatine göre (UTC+3) 07:15 Kahvaltı ve 15:50 Akşam Yemeği zamanla
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule('cepteyurt_meal_breakfast')
    where exists (select 1 from cron.job where jobname = 'cepteyurt_meal_breakfast');

    perform cron.unschedule('cepteyurt_meal_dinner')
    where exists (select 1 from cron.job where jobname = 'cepteyurt_meal_dinner');

    perform cron.schedule(
      'cepteyurt_meal_breakfast',
      '15 4 * * *',
      $cron$select public.send_daily_meal_notifications('kahvalti');$cron$
    );

    perform cron.schedule(
      'cepteyurt_meal_dinner',
      '50 12 * * *',
      $cron$select public.send_daily_meal_notifications('aksam');$cron$
    );
  end if;
exception
  when others then null;
end $$;

-- ---------------------------------------------------------------------
-- 6. Yarışma / eFootball Bildirim RPC'si (type = 'competition')
-- ---------------------------------------------------------------------
create or replace function public.notify_competition_event(
  p_user_ids uuid[],
  p_title text,
  p_body text default null,
  p_data jsonb default '{}'::jsonb,
  p_include_self boolean default false
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_target uuid;
  v_sent integer := 0;
begin
  if v_uid is null then
    return 0;
  end if;

  if exists (select 1 from public.profiles where id = v_uid and is_blocked) then
    return 0;
  end if;

  if p_user_ids is null or coalesce(array_length(p_user_ids, 1), 0) = 0 then
    return 0;
  end if;

  for v_target in
    select distinct u
    from unnest(p_user_ids) as u
    where u is not null
      and (p_include_self or u <> v_uid)
  loop
    perform public.notify(
      v_target,
      'competition',
      p_title,
      p_body,
      coalesce(p_data, '{}'::jsonb)
    );
    v_sent := v_sent + 1;
  end loop;

  return v_sent;
end;
$$;

grant execute on function public.notify_competition_event(uuid[], text, text, jsonb, boolean) to authenticated;

-- Yeni turnuva duyurusu için tüm aktif öğrencilere bildirim gönderme RPC'si (admin)
create or replace function public.notify_tournament_announced(
  p_title text,
  p_body text,
  p_data jsonb default '{}'::jsonb
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_student record;
  v_sent integer := 0;
begin
  if not public.is_admin() then
    raise exception 'Yetkisiz işlem';
  end if;

  for v_student in
    select id
    from public.profiles
    where role = 'student'
      and not is_blocked
  loop
    perform public.notify(
      v_student.id,
      'competition',
      p_title,
      p_body,
      coalesce(p_data, '{}'::jsonb)
    );
    v_sent := v_sent + 1;
  end loop;

  return v_sent;
end;
$$;

grant execute on function public.notify_tournament_announced(text, text, jsonb) to authenticated;
