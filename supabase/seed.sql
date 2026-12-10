-- =====================================================================
-- Malatya Yurt Öğrencileri Mobil Platformu — Başlangıç / Örnek Verisi
-- =====================================================================

insert into public.dormitories (id, name, dorm_type, address, district, postal_code, lat, lng, phone, nearest_stop, laundry_machine_count) values
  ('00000000-0000-0000-0000-000000000001', 'Battalgazi Kız Yurdu',        'kiz',   'Bulgurlu Mah. İnönü Üniversitesi Kampüsü Küme Evleri No: 12', 'Battalgazi', '44210', 38.3325, 38.4361, '0422 341 00 10', 'Kampüs Doğu Durağı (Trambüs & 17B)', 17),
  ('00000000-0000-0000-0000-000000000002', 'Beydağı Kız Yurdu',           'kiz',   'Üniversite Mah. Elazığ Yolu 10. Km No: 4',                    'Battalgazi', '44210', 38.3362, 38.4290, '0422 341 00 22', 'Üniversite Ana Giriş Durağı',       15),
  ('00000000-0000-0000-0000-000000000003', 'Eşref Bitlis Erkek Yurdu',    'erkek', 'Bulgurlu Mah. Kanyon Cad. No: 8',                             'Battalgazi', '44210', 38.3298, 38.4410, '0422 341 00 35', 'Teknopark / Yurtlar Durağı',        17),
  ('00000000-0000-0000-0000-000000000004', 'İlhan Akıncı Erkek Yurdu',    'erkek', 'Çilesiz Mah. Fahri Kayahan Blv. No: 64',                      'Yeşilyurt',  '44090', 38.3415, 38.2882, '0422 212 44 50', 'Fahri Kayahan / Nikah Sarayı Durağı', 14)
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
select d.id, b from public.dormitories d, unnest(array['A Blok', 'B Blok', 'C Blok']) b
on conflict do nothing;

insert into public.canteen_items (dormitory_id, category, name, price, sort_order) values
  (null, 'Ekstra Ana Yemekler',      'Tavuk Döner (Porsiyon)',   110, 1),
  (null, 'Ekstra Ana Yemekler',      'Izgara Köfte Ekmek',        95, 2),
  (null, 'Ekstra Ana Yemekler',      'Soslu Makarna',             60, 3),
  (null, 'Tost & Sandviç',           'Kaşarlı Tost',              45, 1),
  (null, 'Tost & Sandviç',           'Karışık Bazlama Tost',      65, 2),
  (null, 'Sıcak / Soğuk İçecekler',  'Demleme Çay',               10, 1),
  (null, 'Sıcak / Soğuk İçecekler',  'Türk Kahvesi / Filtre',     35, 2),
  (null, 'Sıcak / Soğuk İçecekler',  'Soğuk İçecek (Kutu)',       30, 3),
  (null, 'Atıştırmalıklar',          'Gofret / Bisküvi',          15, 1),
  (null, 'Atıştırmalıklar',          'Kayısılı Bar & Kuruyemiş',  30, 2);

-- Ulaşım ve Ring Hatları
insert into public.transport_routes (id, dormitory_id, name, route_kind, direction, stop_name) values
  ('00000000-0000-0000-0000-000000000101', null, 'Kampüs İçi Ücretsiz Ring',                  'ring', 'Yurtlar Bölgesi → Mühendislik → Tıp Fakültesi → Kütüphane', 'Yurtlar Önü Ana Durak'),
  ('00000000-0000-0000-0000-000000000102', null, 'Trambüs (100. Yıl – MAŞTİ – Üniversite)',   'tram', 'Üniversite ↔ Merkez (Soykan) ↔ MAŞTİ Otogar',               'Üniversite Trambüs İstasyonu'),
  ('00000000-0000-0000-0000-000000000103', null, '17B Belediye Otobüsü (Fahri Kayahan – Kampüs)', 'bus', 'Yeşilyurt / Fahri Kayahan ↔ Merkez ↔ Kampüs Yurtlar',    'Kampüs Doğu Durağı')
on conflict (id) do nothing;

insert into public.transport_departures (route_id, day_kind, departure_time)
select '00000000-0000-0000-0000-000000000101'::uuid, 'weekday'::day_type, t::time
from unnest(array['07:45','08:00','08:15','08:30','09:00','10:00','12:00','13:30','15:00','17:00','18:30','21:00']) t;

insert into public.transport_departures (route_id, day_kind, departure_time)
select '00000000-0000-0000-0000-000000000102'::uuid, 'weekday'::day_type, t::time
from unnest(array['07:00','07:30','08:00','08:30','09:00','10:00','12:00','14:00','16:00','17:30','19:00','21:30','22:30']) t;

-- Örnek Malatya Mekan Önerileri
insert into public.places (name, tags, description, address, lat, lng, transport_note, student_discount) values
  ('Kanalboyu Kitap & Kahve Evi', array['sessiz_ders','sosyal'], 'Üst katı tamamen sessiz çalışma alanı, her masada priz ve hızlı Wi-Fi var.', 'Kanalboyu Cad. Merkez / Malatya', 38.3485, 38.3180, 'Trambüs ile Merkez durağında inip 5 dk yürüyüş', true),
  ('Kampüs Ev Yemekleri Lokantası', array['uygun_yemek'], '3 çeşit sulu yemek + ayran öğrenciye özel indirimli.', 'Üniversite Mah. Kampüs Karşısı', 38.3380, 38.4260, 'Yurttan yürüyerek 10 dk veya 17B otobüsü', true),
  ('7/24 Vize-Final Çalışma Kafe', array['sessiz_ders','gece_acik'], 'Sınav dönemlerinde sabaha kadar açık, çay ikramı var.', 'Fahri Kayahan Blv. Yeşilyurt / Malatya', 38.3401, 38.2910, '17B otobüsü doğrudan önünden geçiyor', false);

-- İlk sistem yöneticisi ve yurt memuru daveti örnekleri:
-- insert into public.staff_invites (email, role, full_name) values ('yonetici@malatyayurt.gov.tr', 'admin', 'Sistem Yöneticisi');
-- insert into public.staff_invites (email, role, dormitory_id, full_name)
-- values ('memur.esrefbitlis@kyk.gov.tr', 'staff', '00000000-0000-0000-0000-000000000003', 'Yurt Memuru');
