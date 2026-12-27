-- =====================================================================
-- 0016: Kayıt Ekranında (anon) Yurt Listesi Okuma İzni
-- =====================================================================

drop policy if exists dorms_read on public.dormitories;
create policy dorms_read on public.dormitories
  for select to anon, authenticated
  using (true);
