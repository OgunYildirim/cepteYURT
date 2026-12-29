-- Canlı Supabase veritabanındaki mevcut troll/test Mezat ilanlarını temizleyip
-- gerçekçi yurt öğrenci ilanlarını mevcut öğrenci profillerine dağıtarak ekler.
-- Supabase Dashboard -> SQL Editor üzerinden tek seferde çalıştırılabilir.

do $$
declare
  v_students uuid[];
  v_dorms    uuid[];
  v_types    text[];
  v_count    integer;
  v_idx      integer;
  v_uid      uuid;
  v_dorm     uuid;
  v_type     text;
begin
  select
    array_agg(p.id order by p.created_at),
    array_agg(p.dormitory_id order by p.created_at),
    array_agg(coalesce(d.dorm_type::text, 'erkek') order by p.created_at)
  into v_students, v_dorms, v_types
  from public.profiles p
  left join public.dormitories d on d.id = p.dormitory_id
  where p.role = 'student' and not p.is_blocked;

  v_count := coalesce(array_length(v_students, 1), 0);
  if v_count = 0 then
    raise exception 'En az 1 aktif öğrenci profili bulunamadı.';
  end if;

  -- Eski test/troll Mezat ilanlarını ve bağlı mezat sohbetlerini temizle
  delete from public.conversations where kind = 'mezat';
  delete from public.mezat_items;

  -- 1. Satılık Mini Buzdolabı (Tüm Yurtlar)
  v_idx := 1;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, 'all', 'satilik', 'Mini Buzdolabı',
    'Regal 90L Mini Buzdolabı (Temiz)',
    'Oda arkadaşım mezun olduğu için satıyorum. Sessiz çalışıyor, buzluğu sağlam. Yurtta teslim edebilirim.',
    2850, null, 'active', now() - interval '2 hours'
  );

  -- 2. Kiralık Bilimsel Hesap Makinesi (Tüm Yurtlar)
  v_idx := 2;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, 'all', 'kiralik', 'Elektronik',
    'Casio FX-991EX Bilimsel Hesap Makinesi',
    'Vize ve final haftaları için haftalık kiralıyorum. Sınav öncesi blok girişinde teslim.',
    80, 'haftalik', 'active', now() - interval '5 hours'
  );

  -- 3. Satılık Kettle / Su Isıtıcısı (Sadece Yurdum)
  v_idx := 3;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, case when v_dorm is not null then 'dorm' else 'all' end, 'satilik', 'Elektronik',
    'Sinbo Çelik Kettle (1.7L)',
    'Sorunsuz çalışıyor, kireçsiz. Yurt odasında çay-kahve için çok pratik. Pazarlık payı az da olsa var.',
    280, null, 'active', now() - interval '9 hours'
  );

  -- 4. Satılık Mühendislik / KPSS Kitap Seti (Tüm Yurtlar)
  v_idx := 4;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, 'all', 'satilik', 'Ders Kitabı',
    'Diferansiyel Denklemler + Lineer Cebir Kitapları',
    'İnönü Üniversitesi ders notlarıyla birlikte verilecektir. İçleri temiz, sadece kurşun kalemle birkaç not var.',
    220, null, 'active', now() - interval '14 hours'
  );

  -- 5. Kiralık Krampon / Halı Saha Ayakkabısı (Erkek/Kız Yurtlarına Özel)
  v_idx := 1;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  v_type := v_types[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, case when v_type = 'kiz' then 'female_dorms' else 'male_dorms' end, 'kiralik', 'Spor',
    '42 Numara Halı Saha Ayakkabısı + Dizlik',
    'Akşam halı saha maçı olan arkadaşlara günlük kiralık. Temiz ve kokusuzdur.',
    60, 'gunluk', 'active', now() - interval '1 day'
  );

  -- 6. Satılık Katlanır Masa & LED Masa Lambası (Tüm Yurtlar)
  v_idx := 2;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, 'all', 'satilik', 'Mobilya',
    'Yatak Üstü Katlanır Çalışma Masası + USB Lamba',
    'Ranzada ders çalışırken çok işe yarıyor, çiziksiz. USB lambasıyla birlikte set olarak veriyorum.',
    340, null, 'active', now() - interval '1 day 6 hours'
  );

  -- 7. Satılık 5''li Akım Korumalı Priz (Sadece Yurdum)
  v_idx := 3;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, case when v_dorm is not null then 'dorm' else 'all' end, 'satilik', 'Elektronik',
    'Tunçmatik 3m 5''li Akım Korumalı Uzatma Priz',
    'Laptop ve monitör için kullandım, sıfır ayarında. Oda değişikliği sebebiyle fazladan kaldı.',
    310, null, 'active', now() - interval '2 days'
  );

  -- 8. Kiralık Bluetooth Hoparlör / Projeksiyon (Tüm Yurtlar)
  v_idx := 4;
  v_uid := v_students[((v_idx - 1) % v_count) + 1];
  v_dorm := v_dorms[((v_idx - 1) % v_count) + 1];
  insert into public.mezat_items (user_id, dormitory_id, visibility, listing_type, category, title, description, price, rental_period, status, created_at)
  values (
    v_uid, v_dorm, 'all', 'kiralik', 'Elektronik',
    'JBL Go 3 Bluetooth Hoparlör',
    'Hafta sonu yurt etkinlikleri veya piknik için haftalık kiralık. Şarjı tam teslim edilir.',
    90, 'haftalik', 'active', now() - interval '2 days 10 hours'
  );
end $$;
