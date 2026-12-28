-- Forum ve Mezat için 3 seviyeli yurt kapsamı:
-- 'all' (Tüm Yurtlar), 'female_dorms' (Sadece Kız Yurtları), 'male_dorms' (Sadece Erkek Yurtları), 'dorm' (Sadece Kendi Yurdu).

alter table public.forum_topics
  add column if not exists visibility text not null default 'all';

alter table public.forum_topics
  drop constraint if exists forum_topics_visibility_check;
alter table public.forum_topics
  add constraint forum_topics_visibility_check
  check (visibility in ('all', 'female_dorms', 'male_dorms', 'dorm'));

update public.forum_topics
set visibility = 'dorm'
where dormitory_id is not null and visibility = 'all';

create index if not exists forum_topics_visibility_idx
  on public.forum_topics (visibility, expires_at desc, created_at desc);

alter table public.mezat_items
  add column if not exists visibility text not null default 'all';

alter table public.mezat_items
  drop constraint if exists mezat_items_visibility_check;
alter table public.mezat_items
  add constraint mezat_items_visibility_check
  check (visibility in ('all', 'female_dorms', 'male_dorms', 'dorm'));

create index if not exists mezat_items_visibility_idx
  on public.mezat_items (status, visibility, created_at desc);

-- Öğrencinin yurt kapsamına göre içerik görüp göremeyeceğini kontrol eden yardımcı fonksiyon.
create or replace function public.can_view_dorm_scope(
  p_visibility text,
  p_target_dorm_id uuid,
  p_owner_id uuid
) returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    is_admin()
    or p_owner_id = (select auth.uid())
    or p_visibility is null
    or p_visibility = 'all'
    or (
      p_visibility = 'dorm'
      and p_target_dorm_id is not null
      and exists (
        select 1 from public.profiles pr
        where pr.id = (select auth.uid())
          and pr.dormitory_id = p_target_dorm_id
      )
    )
    or (
      p_visibility in ('female_dorms', 'male_dorms')
      and exists (
        select 1
        from public.profiles pr
        join public.dormitories d on d.id = pr.dormitory_id
        where pr.id = (select auth.uid())
          and (
            (p_visibility = 'female_dorms' and d.dorm_type = 'kiz')
            or (p_visibility = 'male_dorms' and d.dorm_type = 'erkek')
          )
      )
    );
$$;

drop policy if exists forum_topics_read on public.forum_topics;
create policy forum_topics_read on public.forum_topics for select to authenticated using (
  is_admin()
  or (
    expires_at > now()
    and exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'student' and not p.is_blocked)
    and public.can_view_dorm_scope(visibility, dormitory_id, user_id)
  )
);

drop policy if exists forum_comments_read on public.forum_comments;
create policy forum_comments_read on public.forum_comments for select to authenticated using (
  is_admin()
  or (
    exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'student' and not p.is_blocked)
    and exists (
      select 1 from public.forum_topics t
      where t.id = topic_id
        and t.expires_at > now()
        and public.can_view_dorm_scope(t.visibility, t.dormitory_id, t.user_id)
    )
  )
);

drop policy if exists mezat_items_read on public.mezat_items;
create policy mezat_items_read on public.mezat_items for select to authenticated using (
  is_admin()
  or (
    is_active_student()
    and status = 'active'
    and public.can_view_dorm_scope(visibility, dormitory_id, user_id)
  )
);
