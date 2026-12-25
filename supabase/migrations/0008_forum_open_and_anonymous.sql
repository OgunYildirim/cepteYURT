-- Toplu Forum: hesap/yurt doğrulaması kısıtını kaldır ve anonim konu/yorum desteğini ekle.

alter table public.forum_topics
  add column if not exists is_anonymous boolean not null default false;

alter table public.forum_comments
  add column if not exists is_anonymous boolean not null default false;

drop policy if exists forum_topics_read on public.forum_topics;
create policy forum_topics_read on public.forum_topics for select to authenticated using (
  is_admin()
  or (
    expires_at > now()
    and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  )
);

drop policy if exists forum_topics_insert on public.forum_topics;
create policy forum_topics_insert on public.forum_topics for insert to authenticated with check (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  and user_id = auth.uid()
  and expires_at > now()
  and expires_at <= now() + interval '3 days'
);

drop policy if exists forum_comments_read on public.forum_comments;
create policy forum_comments_read on public.forum_comments for select to authenticated using (
  is_admin()
  or (
    exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
    and exists (select 1 from public.forum_topics t where t.id = topic_id and t.expires_at > now())
  )
);

drop policy if exists forum_comments_insert on public.forum_comments;
create policy forum_comments_insert on public.forum_comments for insert to authenticated with check (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  and user_id = auth.uid()
  and exists (select 1 from public.forum_topics t where t.id = topic_id and t.expires_at > now())
);
