-- =====================================================================
-- cepteYURT — Malatya Yurt Öğrencileri Mobil Platformu
-- Başlangıç / Örnek Verisi (7 Yurt: 3 Kız, 4 Erkek)
-- =====================================================================

insert into public.dormitories (id, name, dorm_type, address, district, postal_code, lat, lng, phone, nearest_stop, laundry_machine_count) values
  ('00000000-0000-0000-0000-000000000001', 'Eşref Bitlis Kız Öğrenci Yurdu',      'kiz',   'Bulgurlu Mah. Cuma Sok. No: 12-14',                                          'Battalgazi', '44210', 38.3325, 38.4361, '0422 502 09 94', 'Kampüs Doğu Durağı (Trambüs & 17B)', 17),
  ('00000000-0000-0000-0000-000000000002', 'Malatya Kız Öğrenci Yurdu',           'kiz',   'Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7',                        'Battalgazi', '44210', 38.3362, 38.4290, '0422 341 05 08', 'Üniversite Ana Giriş Durağı',       15),
  ('00000000-0000-0000-0000-000000000003', 'Gözde Kız Öğrenci Yurdu',             'kiz',   'Orduzu Mah. Kanyon Cad. Beydağı Öğrenci Yurdu Müdürlüğü Blok No: 17/1',     'Battalgazi', '44210', 38.3390, 38.4420, null,             'Teknopark / Yurtlar Durağı',        14),
  ('00000000-0000-0000-0000-000000000004', 'İlhan Akıncı Erkek Öğrenci Yurdu',    'erkek', 'Üniversite Mah. Üniversite Bulvarı No: 5',                                   'Battalgazi', '44210', 38.3340, 38.4320, '0422 503 00 71', 'Üniversite Merkez Durağı',          17),
  ('00000000-0000-0000-0000-000000000005', 'Beydağı A Blok Erkek Öğrenci Yurdu',  'erkek', 'Orduzu Mah. Elazığ Bulvarı No: 7 (A Blok)',                                  'Battalgazi', '44210', 38.3408, 38.4455, '0422 371 16 71', 'Elazığ Yolu / Beydağı Durağı',      17),
  ('00000000-0000-0000-0000-000000000006', 'Beydağı B Blok Erkek Öğrenci Yurdu',  'erkek', 'Orduzu Mah. Elazığ Bulvarı No: 7 (B Blok)',                                  'Battalgazi', '44210', 38.3412, 38.4465, '0422 371 16 71', 'Elazığ Yolu / Beydağı Durağı',      17),
  ('00000000-0000-0000-0000-000000000007', 'Battalgazi Erkek Öğrenci Yurdu',      'erkek', 'Bulgurlu Mah. Elazığ Bulvarı No: 83',                                        'Battalgazi', '44210', 38.3385, 38.4395, '0422 311 11 45', 'Battalgazi / Elazığ Yolu Durağı',   17)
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
  ('00000000-0000-0000-0000-000000000101', null, 'Kampüs İçi Ücretsiz Ring',                      'ring', 'Yurtlar Bölgesi → Mühendislik → Tıp Fakültesi → Kütüphane', 'Yurtlar Önü Ana Durak'),
  ('00000000-0000-0000-0000-000000000102', null, 'Trambüs (100. Yıl – MAŞTİ – Üniversite)',       'tram', 'Üniversite ↔ Merkez (Soykan) ↔ MAŞTİ Otogar',               'Üniversite Trambüs İstasyonu'),
  ('00000000-0000-0000-0000-000000000103', null, '17B Belediye Otobüsü (Fahri Kayahan – Kampüs)', 'bus',  'Yeşilyurt / Fahri Kayahan ↔ Merkez ↔ Kampüs Yurtlar',       'Kampüs Doğu Durağı')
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

-- Varsayılan GSB Wi-Fi ağı kuralı (ilk öğrenci kaydı kontrolü)
insert into public.gsb_network_rules (id, dormitory_id, ssid_patterns, allowed_cidrs, is_active) values
  (
    '00000000-0000-0000-0000-000000000201',
    null,
    array['GSBWIFI', 'GSB-WIFI', 'GSB_WIFI', 'GSB', 'KYKWIFI', 'KYK-WIFI', 'KYK_WIFI'],
    '{}'::cidr[],
    true
  )
on conflict (id) do nothing;

-- İlk sistem yöneticisi ve yurt memuru daveti örnekleri:
-- insert into public.staff_invites (email, username, role, full_name)
-- values ('yonetici@cepteyurt.gov.tr', 'yonetici', 'admin', 'Sistem Yöneticisi');
-- insert into public.staff_invites (email, username, role, dormitory_id, full_name)
-- values ('memur.ilhanakinci@kyk.gov.tr', 'memur.ilhanakinci', 'staff', '00000000-0000-0000-0000-000000000004', 'Yurt Memuru');
