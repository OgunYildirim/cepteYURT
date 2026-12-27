-- =====================================================================
-- 0014: Beydağı B Blok Erkek Öğrenci Yurdu Konum Güncellemesi (Kaşifler Sok.)
-- =====================================================================

update public.dormitories set
  address = 'Üniversite Mah. Kaşifler Sok. (Beydağı B Blok)',
  lat = 38.340155,
  lng = 38.419328,
  nearest_stop = 'Üniversite / Kaşifler Sok. Durağı'
where id = '00000000-0000-0000-0000-000000000006';
