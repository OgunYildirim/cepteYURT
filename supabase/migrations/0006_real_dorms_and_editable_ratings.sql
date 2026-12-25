-- =====================================================================
-- 0006: Gerçek Malatya KYK yurt konum/adresleri & yemek puanı güncelleme izni
-- =====================================================================

-- 1) Öğrencinin verdiği yemek puanını sonradan değiştirebilmesi için RLS UPDATE politikası
drop policy if exists ratings_own_update on public.meal_ratings;
create policy ratings_own_update on public.meal_ratings
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.is_active_student());

-- 2) Tüm Malatya KYK yurtlarının doğrulanmış güncel adres ve GPS koordinatları
update public.dormitories set
  address = 'Bulgurlu Mah. Cuma Sok. No: 12-14',
  lat = 38.3455,
  lng = 38.4162,
  phone = '0422 502 09 94',
  nearest_stop = 'Maksan / Bulgurlu Durağı (Trambüs & 17B)'
where id = '00000000-0000-0000-0000-000000000001';

update public.dormitories set
  address = 'Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7',
  lat = 38.3349,
  lng = 38.4308,
  phone = '0422 341 05 08',
  nearest_stop = 'Diş Hekimliği / Rektörlük Durağı'
where id = '00000000-0000-0000-0000-000000000002';

update public.dormitories set
  address = 'Orduzu Mah. Kanyon Cad. Beydağı Öğrenci Yurdu Müdürlüğü Blok No: 17/1',
  lat = 38.3506,
  lng = 38.3686,
  phone = null,
  nearest_stop = 'Seyrantepe / Beydağı Durağı'
where id = '00000000-0000-0000-0000-000000000003';

update public.dormitories set
  address = 'Üniversite Mah. Elazığ Bulvarı No: 5 (Kampüs Doğu)',
  lat = 38.3295,
  lng = 38.4502,
  phone = '0422 503 00 71',
  nearest_stop = 'BESYO / Yonca Kavşak Durağı'
where id = '00000000-0000-0000-0000-000000000004';

update public.dormitories set
  address = 'Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (A Blok)',
  lat = 38.3494,
  lng = 38.3665,
  phone = '0422 371 16 71',
  nearest_stop = 'Seyrantepe / Malatya Anadolu Lisesi Durağı'
where id = '00000000-0000-0000-0000-000000000005';

update public.dormitories set
  address = 'Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (B Blok)',
  lat = 38.3495,
  lng = 38.3677,
  phone = '0422 371 16 71',
  nearest_stop = 'Seyrantepe / Elazığ Yolu Durağı'
where id = '00000000-0000-0000-0000-000000000006';

update public.dormitories set
  address = 'Bulgurlu Mah. Elazığ Bulvarı No: 83/5',
  lat = 38.3476,
  lng = 38.4052,
  phone = '0422 311 11 45',
  nearest_stop = 'Battalgazi Erkek Yurdu Durağı'
where id = '00000000-0000-0000-0000-000000000007';
