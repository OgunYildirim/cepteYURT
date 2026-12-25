-- =====================================================================
-- 0003: Row Level Security, Storage, Realtime ve zamanlanmış görevler
-- =====================================================================

-- Tüm tablolarda RLS aç
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- ---- Yurtlar & bloklar ------------------------------------------------
create policy dorms_read   on public.dormitories for select to authenticated using (true);
create policy dorms_staff_update on public.dormitories for update to authenticated
  using (is_admin() or (is_staff() and id = my_dorm()))
  with check (is_admin() or (is_staff() and id = my_dorm()));
create policy dorms_admin_write on public.dormitories for all to authenticated
  using (is_admin()) with check (is_admin());

create policy blocks_read  on public.dorm_blocks for select to authenticated using (true);
create policy blocks_admin on public.dorm_blocks for all to authenticated
  using (is_admin()) with check (is_admin());

-- staff_invites yalnızca service_role / sistem yöneticisi
create policy invites_admin on public.staff_invites for all to authenticated
  using (is_admin()) with check (is_admin());

-- gsb_network_rules `allowed_cidrs` içerdiği için yalnızca yönetici / service_role erişir.
-- İstemciler hassas olmayan SSID desenlerini `app_settings` içinden okur.
create policy gsb_rules_admin on public.gsb_network_rules for all to authenticated
  using (is_admin()) with check (is_admin());

-- ---- Profiller ----------------------------------------------------------
create policy profiles_self_read   on public.profiles for select to authenticated using (id = auth.uid() or is_admin());
create policy profiles_self_update on public.profiles for update to authenticated
  using (id = auth.uid() or is_admin()) with check (id = auth.uid() or is_admin());

create policy tokens_own on public.device_tokens for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy settings_read  on public.app_settings for select to authenticated using (true);
create policy settings_anon_gsb_read on public.app_settings for select to anon
  using (key in ('gsb_enforce_registration', 'gsb_allowed_ssids'));
create policy settings_admin on public.app_settings for all to authenticated
  using (is_admin()) with check (is_admin());

create policy notif_own_read   on public.notifications for select to authenticated using (user_id = auth.uid());
create policy notif_admin_read on public.notifications for select to authenticated using (is_admin());
create policy notif_admin_insert on public.notifications for insert to authenticated with check (is_admin());
create policy notif_own_update on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notif_own_delete on public.notifications for delete to authenticated using (user_id = auth.uid());

-- Günlük yemekhane yorumları: yalnızca aktif öğrenciler kendi yurdu + bugün + açık saat penceresi
create policy meal_comments_read on public.meal_comments for select to authenticated using (
  is_admin()
  or (
    is_active_student()
    and dormitory_id = my_dorm()
    and meal_date = (now() at time zone 'Europe/Istanbul')::date
    and kind = current_meal_comment_kind()
  )
);
create policy meal_comments_insert on public.meal_comments for insert to authenticated with check (
  is_active_student()
  and user_id = auth.uid()
  and dormitory_id = my_dorm()
  and meal_date = (now() at time zone 'Europe/Istanbul')::date
  and kind = current_meal_comment_kind()
);
create policy meal_comments_delete on public.meal_comments for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

-- ---- Duyurular ------------------------------------------------------------
create policy ann_read on public.announcements for select to authenticated using (
  is_admin() or (dormitory_id = my_dorm() and (
    is_staff()
    or cardinality(target_block_ids) = 0
    or my_block() = any (target_block_ids))));
create policy ann_staff_insert on public.announcements for insert to authenticated
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));
create policy ann_staff_update on public.announcements for update to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));
create policy ann_staff_delete on public.announcements for delete to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()));

-- ---- Yemek ------------------------------------------------------------------
create policy meals_read on public.meals for select to authenticated
  using (is_admin() or dormitory_id = my_dorm());
create policy meals_staff_write on public.meals for all to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));

create policy ratings_own_read on public.meal_ratings for select to authenticated using (user_id = auth.uid());
create policy ratings_insert on public.meal_ratings for insert to authenticated with check (
  user_id = auth.uid() and is_active_student()
  and exists (select 1 from meals m where m.id = meal_id and m.dormitory_id = my_dorm()));
create policy ratings_own_update on public.meal_ratings for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and is_active_student());

create policy attendance_own_read on public.meal_attendance for select to authenticated using (user_id = auth.uid());
create policy attendance_insert on public.meal_attendance for insert to authenticated with check (
  user_id = auth.uid() and is_active_student()
  and exists (select 1 from meals m where m.id = meal_id and m.dormitory_id = my_dorm()));
create policy attendance_update on public.meal_attendance for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy mreq_insert on public.meal_requests for insert to authenticated
  with check (user_id = auth.uid() and is_active_student() and dormitory_id = my_dorm());
create policy mreq_own_delete on public.meal_requests for delete to authenticated
  using (user_id = auth.uid() or is_admin()
         or (is_staff() and dormitory_id = my_dorm()));
create policy msup_own on public.meal_request_supports for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and is_active_student()
    and exists (select 1 from meal_requests r where r.id = request_id and r.dormitory_id = my_dorm()));

-- ---- Biletler ---------------------------------------------------------------
-- Öğrenci yalnızca kendi biletlerini görür. Personel `staff_tickets` görünümünü kullanır.
create policy tickets_own_read on public.tickets for select to authenticated using (user_id = auth.uid());
create policy tickets_insert on public.tickets for insert to authenticated with check (
  user_id = auth.uid() and is_active_student() and dormitory_id = my_dorm() and status = 'iletildi');
create policy tevents_own_read on public.ticket_events for select to authenticated
  using (exists (select 1 from tickets t where t.id = ticket_id and t.user_id = auth.uid()));

-- ---- Çamaşırhane --------------------------------------------------------------
create policy machines_read on public.laundry_machines for select to authenticated
  using (is_admin() or dormitory_id = my_dorm());
create policy lsessions_own_read on public.laundry_sessions for select to authenticated using (user_id = auth.uid());

-- ---- Kantin & ulaşım -----------------------------------------------------------
create policy canteen_read on public.canteen_items for select to authenticated using (true);
create policy canteen_write on public.canteen_items for all to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));

create policy routes_read on public.transport_routes for select to authenticated using (true);
create policy routes_write on public.transport_routes for all to authenticated
  using (is_admin() or (is_staff() and dormitory_id = my_dorm()))
  with check (is_admin() or (is_staff() and dormitory_id = my_dorm()));
create policy deps_read on public.transport_departures for select to authenticated using (true);
create policy deps_write on public.transport_departures for all to authenticated
  using (is_admin() or exists (select 1 from transport_routes r
         where r.id = route_id and is_staff() and r.dormitory_id = my_dorm()))
  with check (is_admin() or exists (select 1 from transport_routes r
         where r.id = route_id and is_staff() and r.dormitory_id = my_dorm()));

-- ---- Becayiş ------------------------------------------------------------------------
-- Yurt tipi (Kız/Erkek) uyumsuz ilanlar otomatik gizlenir. Memurlar erişemez.
create policy swap_read on public.swap_listings for select to authenticated using (
  user_id = auth.uid() or is_admin()
  or (is_active_student() and status = 'active' and expires_at > now()
      and dorm_type_of(from_dorm_id) = my_dorm_type()));
create policy swap_insert on public.swap_listings for insert to authenticated with check (
  user_id = auth.uid() and is_active_student() and from_dorm_id = my_dorm()
  and status = 'active' and dorms_all_of_type(target_dorm_ids, my_dorm_type()));
create policy swap_update_own on public.swap_listings for update to authenticated
  using (user_id = auth.uid() or is_admin())
  with check (user_id = auth.uid() or is_admin());
create policy swap_delete_own on public.swap_listings for delete to authenticated
  using (user_id = auth.uid() or is_admin());

create policy smatch_read on public.swap_matches for select to authenticated using (
  exists (select 1 from swap_listings l where l.id in (listing_a, listing_b) and l.user_id = auth.uid()));

create policy sreq_read on public.swap_requests for select to authenticated using (
  requester_id = auth.uid()
  or exists (select 1 from swap_listings l where l.id = listing_id and l.user_id = auth.uid()));
create policy sreq_insert on public.swap_requests for insert to authenticated with check (
  requester_id = auth.uid() and is_active_student() and status = 'pending'
  and exists (select 1 from swap_listings l where l.id = listing_id and l.status = 'active'
              and l.user_id <> auth.uid() and dorm_type_of(l.from_dorm_id) = my_dorm_type()));
create policy sreq_cancel on public.swap_requests for update to authenticated
  using (requester_id = auth.uid() and status = 'pending')
  with check (requester_id = auth.uid() and status = 'cancelled');

-- ---- Topluluk ilanları ---------------------------------------------------------------
create policy posts_read on public.community_posts for select to authenticated using (
  user_id = auth.uid() or is_admin()
  or (is_active_student() and status = 'open' and (expires_at is null or expires_at > now())
      and (kind in ('second_hand', 'ride', 'game', 'skill') or dormitory_id = my_dorm())));
create policy posts_insert on public.community_posts for insert to authenticated
  with check (user_id = auth.uid() and is_active_student() and status = 'open');
create policy posts_update_own on public.community_posts for update to authenticated
  using (user_id = auth.uid() or is_admin())
  with check (user_id = auth.uid() or is_admin());
create policy posts_delete_own on public.community_posts for delete to authenticated
  using (user_id = auth.uid() or is_admin());

create policy presp_read on public.post_responses for select to authenticated using (
  user_id = auth.uid()
  or exists (select 1 from community_posts p where p.id = post_id and p.user_id = auth.uid()));

-- ---- Sohbet ---------------------------------------------------------------------------
create policy conv_read on public.conversations for select to authenticated using (is_conversation_member(id));
create policy cmem_read on public.conversation_members for select to authenticated
  using (user_id = auth.uid() or is_conversation_member(conversation_id));
create policy msg_read on public.messages for select to authenticated using (is_conversation_member(conversation_id));
create policy msg_insert on public.messages for insert to authenticated
  with check (sender_id = auth.uid() and is_conversation_member(conversation_id));

-- ---- Öğrenci Toplu Forumu (hesap doğrulama kısıtı yok; memurlara kapalı) -------------
create policy forum_topics_read on public.forum_topics for select to authenticated using (
  is_admin()
  or (
    expires_at > now()
    and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  )
);
create policy forum_topics_insert on public.forum_topics for insert to authenticated with check (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  and user_id = auth.uid()
  and expires_at > now()
  and expires_at <= now() + interval '3 days'
);
create policy forum_topics_delete on public.forum_topics for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

create policy forum_comments_read on public.forum_comments for select to authenticated using (
  is_admin()
  or (
    exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
    and exists (select 1 from public.forum_topics t where t.id = topic_id and t.expires_at > now())
  )
);
create policy forum_comments_insert on public.forum_comments for insert to authenticated with check (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'student' and not p.is_blocked)
  and user_id = auth.uid()
  and exists (select 1 from public.forum_topics t where t.id = topic_id and t.expires_at > now())
);
create policy forum_comments_delete on public.forum_comments for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

-- ---- Mezat (Satılık & Kiralık — memurlara tamamen kapalı; telefon gizli) --------------
create policy mezat_items_read on public.mezat_items for select to authenticated using (
  is_admin() or (is_active_student() and status = 'active')
);
create policy mezat_items_insert on public.mezat_items for insert to authenticated with check (
  is_active_student() and user_id = auth.uid()
);
create policy mezat_items_update on public.mezat_items for update to authenticated
  using (user_id = auth.uid() or is_admin()) with check (user_id = auth.uid() or is_admin());
create policy mezat_items_delete on public.mezat_items for delete to authenticated using (
  user_id = auth.uid() or is_admin()
);

create policy mezat_contacts_owner_only on public.mezat_contacts for all to authenticated
  using (owner_id = auth.uid() or is_admin()) with check (owner_id = auth.uid() or is_admin());

-- ---- Mekanlar -------------------------------------------------------------------------
create policy places_read on public.places for select to authenticated using (is_active_student() or is_admin());
create policy places_insert on public.places for insert to authenticated
  with check (is_active_student() and created_by = auth.uid());
create policy places_update on public.places for update to authenticated
  using (created_by = auth.uid() or is_admin()) with check (created_by = auth.uid() or is_admin());
create policy places_delete on public.places for delete to authenticated
  using (created_by = auth.uid() or is_admin());

create policy pvotes_own on public.place_votes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid() and is_active_student());

-- ---- Kişisel araçlar -----------------------------------------------------------------
create policy leave_own on public.leave_entries for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notes_own on public.personal_notes for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---- Moderasyon -----------------------------------------------------------------------
create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = auth.uid());
create policy reports_read_own on public.reports for select to authenticated
  using (reporter_id = auth.uid() or is_admin());
create policy reports_admin_update on public.reports for update to authenticated
  using (is_admin()) with check (is_admin());

-- =====================================================================
-- Görünüm / fonksiyon yetkileri
-- =====================================================================
revoke all on public.public_profiles, public.meal_stats, public.meal_request_view,
  public.staff_tickets, public.staff_ticket_events, public.place_view, public.admin_ticket_stats
  from anon;
grant select on public.public_profiles, public.meal_stats, public.meal_request_view,
  public.staff_tickets, public.staff_ticket_events, public.place_view, public.admin_ticket_stats
  to authenticated;

revoke execute on function public.laundry_tick() from public, anon, authenticated;
revoke execute on function public.cleanup_expired() from public, anon, authenticated;

-- =====================================================================
-- STORAGE
--  ticket-photos        : özel. yol = {dormitory_id}/{user_id}/{dosya}
--  announcement-images  : herkese açık okuma, yalnızca personel yazar. yol = {dormitory_id}/{dosya}
--  post-images          : herkese açık okuma. yol = {user_id}/{dosya}
-- =====================================================================
insert into storage.buckets (id, name, public) values
  ('ticket-photos', 'ticket-photos', false),
  ('announcement-images', 'announcement-images', true),
  ('post-images', 'post-images', true)
on conflict (id) do nothing;

create policy "ticket photos: owner insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'ticket-photos'
    and (storage.foldername(name))[1] = my_dorm()::text
    and (storage.foldername(name))[2] = auth.uid()::text);
create policy "ticket photos: owner or dorm staff read" on storage.objects for select to authenticated
  using (bucket_id = 'ticket-photos' and (
    (storage.foldername(name))[2] = auth.uid()::text
    or is_admin()
    or (is_staff() and (storage.foldername(name))[1] = my_dorm()::text)));

create policy "announcement images: staff write" on storage.objects for insert to authenticated
  with check (bucket_id = 'announcement-images'
    and (is_admin() or (is_staff() and (storage.foldername(name))[1] = my_dorm()::text)));
create policy "announcement images: staff delete" on storage.objects for delete to authenticated
  using (bucket_id = 'announcement-images'
    and (is_admin() or (is_staff() and (storage.foldername(name))[1] = my_dorm()::text)));
create policy "announcement images: public read" on storage.objects for select
  using (bucket_id = 'announcement-images');

create policy "post images: owner insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'post-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "post images: owner delete" on storage.objects for delete to authenticated
  using (bucket_id = 'post-images' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "post images: public read" on storage.objects for select
  using (bucket_id = 'post-images');

-- =====================================================================
-- REALTIME (canlı çamaşırhane, sohbet, bildirim, ilan akışı)
-- =====================================================================
alter publication supabase_realtime add table
  public.laundry_machines, public.messages, public.notifications,
  public.community_posts, public.announcements, public.meal_comments,
  public.forum_topics, public.forum_comments, public.mezat_items;

-- =====================================================================
-- ZAMANLANMIŞ GÖREVLER (Supabase > Database > Extensions'dan pg_cron etkin olmalı)
-- =====================================================================
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('laundry_tick', '* * * * *', 'select public.laundry_tick()');
    perform cron.schedule('cleanup_expired', '*/15 * * * *', 'select public.cleanup_expired()');
  end if;
end $$;
