-- =====================================================================
-- 0004: UGC Engelleme (user_blocks), Otomatik Moderasyon ve Hesap Silme
-- =====================================================================

-- 1) Kullanıcı Engelleme Tablosu
create table if not exists public.user_blocks (
  blocker_id  uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  blocked_id  uuid not null references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create index if not exists user_blocks_blocked_idx on public.user_blocks (blocked_id);

alter table public.user_blocks enable row level security;

drop policy if exists user_blocks_own on public.user_blocks;
create policy user_blocks_own on public.user_blocks for all to authenticated
  using (blocker_id = auth.uid())
  with check (blocker_id = auth.uid());

-- 2) reports tablosuna 'meal_comment' hedef türünü ekle
alter table public.reports drop constraint if exists reports_target_type_check;
alter table public.reports add constraint reports_target_type_check
  check (target_type in (
    'swap_listing', 'community_post', 'forum_topic', 'forum_comment',
    'mezat_item', 'meal_comment', 'message', 'place', 'user'
  ));

-- 3) Mesaj gönderiminde karşılıklı engelleme kontrolü
create or replace function public.check_message_sender() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.sender_id := auth.uid();
  if not is_conversation_member(new.conversation_id)
     or exists (select 1 from profiles where id = auth.uid() and is_blocked) then
    raise exception 'Bu sohbete mesaj gönderemezsiniz.';
  end if;
  if exists (
    select 1
    from conversations c
    join conversation_members m on m.conversation_id = c.id
    join user_blocks b on (
      (b.blocker_id = m.user_id and b.blocked_id = auth.uid())
      or (b.blocker_id = auth.uid() and b.blocked_id = m.user_id)
    )
    where c.id = new.conversation_id
      and not c.is_group
      and m.user_id <> auth.uid()
  ) then
    raise exception 'Engelleme nedeniyle bu kullanıcıya mesaj gönderemezsiniz.';
  end if;
  return new;
end $$;

-- 4) Otomatik Moderasyon: 3 farklı öğrenciden şikayet alan içerik otomatik kaldırılır
create or replace function public.on_report_auto_moderate() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_count integer;
  v_admin record;
begin
  select count(distinct reporter_id) into v_count
  from reports
  where target_type = new.target_type
    and target_id = new.target_id
    and status = 'open';

  if v_count >= 3 then
    if new.target_type = 'community_post' then
      update community_posts set status = 'removed' where id = new.target_id;
    elsif new.target_type = 'swap_listing' then
      update swap_listings set status = 'removed' where id = new.target_id;
    elsif new.target_type = 'mezat_item' then
      update mezat_items set status = 'removed' where id = new.target_id;
    elsif new.target_type = 'forum_topic' then
      delete from forum_topics where id = new.target_id;
    elsif new.target_type = 'forum_comment' then
      delete from forum_comments where id = new.target_id;
    elsif new.target_type = 'meal_comment' then
      delete from meal_comments where id = new.target_id;
    elsif new.target_type = 'place' then
      delete from places where id = new.target_id;
    end if;

    update reports
    set status = 'resolved'
    where target_type = new.target_type
      and target_id = new.target_id
      and status = 'open';

    for v_admin in select id from profiles where role = 'admin' and not is_blocked loop
      perform notify(
        v_admin.id,
        'moderation',
        'Otomatik moderasyon uygulandı',
        new.target_type || ' içeriği 3+ şikayet nedeniyle yayından kaldırıldı.',
        jsonb_build_object('target_type', new.target_type, 'target_id', new.target_id)
      );
    end loop;
  end if;
  return new;
end $$;

drop trigger if exists trg_report_auto_moderate on public.reports;
create trigger trg_report_auto_moderate
  after insert on public.reports
  for each row execute function public.on_report_auto_moderate();

-- 5) Uygulama İçi Kalıcı Hesap Silme (App Store / Google Play zorunluluğu)
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public, auth as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Oturum bulunamadı.';
  end if;

  -- auth.users satırını silmek CASCADE ile profiles ve tüm ilişkili kullanıcı verilerini kalıcı olarak temizler.
  delete from auth.users where id = v_uid;
end $$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
