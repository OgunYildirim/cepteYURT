-- =====================================================================
-- cepteYURT: Malatya Mekan Önerileri — Sponsorlu / Reklam, Süre & İlhan Akıncı Kız Yurdu
-- =====================================================================

alter table public.places
  add column if not exists is_sponsored boolean not null default false,
  add column if not exists campaign_text text,
  add column if not exists sponsor_expires_at timestamptz;

drop view if exists public.place_view;
create view public.place_view as
select
  p.*,
  coalesce(avg(v.rating), 0)::double precision as avg_rating,
  count(v.rating)::integer as vote_count,
  max(case when v.user_id = auth.uid() then v.rating else null end) as my_rating
from public.places p
left join public.place_votes v on v.place_id = p.id
group by p.id;

drop policy if exists "places_admin_write" on public.places;
create policy "places_admin_write" on public.places
  for all using (public.is_admin())
  with check (public.is_admin());

update public.dormitories
   set name = 'İlhan Akıncı Kız Öğrenci Yurdu',
       dorm_type = 'kiz'
 where name ilike '%İlhan Akıncı%';
