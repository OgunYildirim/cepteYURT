-- =====================================================================
-- 0017: 3 Yeni Malatya Yurdu (TÜGVA, Ayşe Kurel, Sultanlar Sarayı)
-- =====================================================================

insert into public.dormitories (
  id, name, dorm_type, address, district, postal_code, lat, lng, phone, nearest_stop, laundry_machine_count
) values
  (
    '00000000-0000-0000-0000-000000000008',
    'TÜGVA Erkek Öğrenci Yurdu',
    'erkek',
    'Orduzu Mah. Yıkılhan Sok. No: 7/A (15 Temmuz Okçular Tepesi)',
    'Battalgazi',
    '44210',
    38.35157,
    38.36439,
    '0552 859 00 14',
    'Seyrantepe / Orduzu Durağı',
    14
  ),
  (
    '00000000-0000-0000-0000-000000000009',
    'Ayşe Kurel Erkek Öğrenci Yurdu',
    'erkek',
    'Üniversite Mah. Karbeyaz Sok. No: 101',
    'Battalgazi',
    '44210',
    38.3367,
    38.4222,
    '0422 341 19 38',
    'Üniversite / Karbeyaz Sok. Durağı',
    12
  ),
  (
    '00000000-0000-0000-0000-000000000010',
    'Sultanlar Sarayı Kız Öğrenci Yurdu',
    'kiz',
    'Göztepe Mah. Fevzi Çakmak Cad. No: 1/1',
    'Battalgazi',
    '44210',
    38.355708,
    38.334330,
    '0422 311 09 09',
    'Göztepe / Fevzi Çakmak Cad. Durağı',
    14
  )
on conflict (id) do update set
  name = excluded.name,
  dorm_type = excluded.dorm_type,
  address = excluded.address,
  district = excluded.district,
  postal_code = excluded.postal_code,
  lat = excluded.lat,
  lng = excluded.lng,
  phone = excluded.phone,
  nearest_stop = excluded.nearest_stop,
  laundry_machine_count = excluded.laundry_machine_count;

insert into public.dorm_blocks (dormitory_id, name)
select d.id, b
from public.dormitories d, unnest(array['A Blok', 'B Blok', 'C Blok']) b
where d.id in (
  '00000000-0000-0000-0000-000000000008',
  '00000000-0000-0000-0000-000000000009',
  '00000000-0000-0000-0000-000000000010'
)
on conflict do nothing;
