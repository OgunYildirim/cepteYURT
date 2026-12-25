-- =====================================================================
-- 0005: Yönetici (Admin) bildirim gönderme ve gönderilenleri görme RLS politikaları
-- =====================================================================

drop policy if exists notif_admin_read on public.notifications;
create policy notif_admin_read on public.notifications
  for select to authenticated
  using (public.is_admin());

drop policy if exists notif_admin_insert on public.notifications;
create policy notif_admin_insert on public.notifications
  for insert to authenticated
  with check (public.is_admin());
