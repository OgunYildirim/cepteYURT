-- =====================================================================
-- cepteYURT — Aralık 2026 Yurt Yemek Menüsü (1.12.2026 – 31.12.2026)
-- 7 aktif yurdun tamamına 31 gün × 2 öğün = 62 kayıt/yurt (toplam 434) yükler.
-- Tekrar çalıştırıldığında mevcut kayıtları günceller (idempotent).
-- =====================================================================

with raw_menu (meal_date, kind, items) as (
  values
    -- 1. Hafta (1 Aralık – 6 Aralık)
    ('2026-12-01'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Sosis Kızartma', 'Dereotlu Poğaça', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-01'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Ayran Aşı Ç.', 'Tavuk Baget / Çiğköfte Dürüm', 'Köri Soslu Makarna', 'Salata']),
    ('2026-12-02'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Simit', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-02'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Domates Ç.', 'Et Tantuni / Tavuk Tantuni / Patatesli Köfte', 'Salçalı Makarna', 'Ayran', 'Turşu']),
    ('2026-12-03'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Mevsim Sebzeleri Söğüş', 'Milföy Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-03'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Sebze Ç.', 'Lahmacun / Tavuk Pide / Lahana Yaprak Sarma', 'Mantı', 'Salata']),
    ('2026-12-04'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Karışık Pizza', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-04'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Köz Patlıcan Ç.', 'Et Fajita / Tavuk Fajita / Karnabahar Graten', 'Şehriyeli Bulgur Pilavı', 'Patates Salatası']),
    ('2026-12-05'::date, 'kahvalti'::meal_kind, array['Peynirli Omlet', 'Karışık Kızartma', 'Pişi (3 adet)', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-05'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Klasik Ç.', 'Etli Nohut / Kıymalı Yumurta', 'Pirinç Pilavı', 'Cevizli Baklava']),
    ('2026-12-06'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-06'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / ...', 'Piliç Topkapı / Sebzeli ...', 'Bulgur Pilavı', 'Browni']),

    -- 2. Hafta (7 Aralık – 13 Aralık)
    ('2026-12-07'::date, 'kahvalti'::meal_kind, array['Sade Omlet', 'Patates Salatası', 'Zeytinli/Peynirli Açma', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-07'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Havuç Ç.', 'Orman Kebabı / Tavuk Sote / Bezelye veya Barbunya', 'Pirinç Pilavı', 'Mercimek Köfte']),
    ('2026-12-08'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Pankek + Bal-Tereyağ', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-08'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Sebze Ç.', 'Tavuk Tantuni / Çiğköfte Dürüm', 'Salçalı Makarna', 'Haydari']),
    ('2026-12-09'::date, 'kahvalti'::meal_kind, array['Menemen', 'Patates Kızartması', 'Milföy Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-09'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Tarhana Ç.', 'Taş Kebabı / Tavuk Şiş / Sebzeli Karışık Kızartma', 'Bulgur Pilavı', 'Turşu']),
    ('2026-12-10'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Salçalı Sosis', 'Sade Poğaça', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-10'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Düğün Ç.', 'Tavuk Baget / Biber Dolma', 'Yoğurtlu Makarna', 'Salata']),
    ('2026-12-11'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Haşlanmış Yumurtalı Patates Salatası', 'Simit', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-11'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Domates Ç.', 'Et Burger / Tavuk Burger / Peynirli Kaşarlı Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu']),
    ('2026-12-12'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Krem Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-12'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Sebze Ç.', 'Tavuk Sote / Kaşarlı Sebzeli Pizza', 'Köri Soslu Makarna', 'Salata']),
    ('2026-12-13'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Patates Kızartması', 'Milföy Börek', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-13'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Tarhana ...', 'Etli Kuru Fasulye / ...', 'Pirinç Pilavı', 'Yoğurt']),

    -- 3. Hafta (14 Aralık – 20 Aralık)
    ('2026-12-14'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Sade Poğaça + Reçel', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-14'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Şehriye Ç.', 'Tavuk Tantuni / Çiğköfte Dürüm', 'Salçalı Makarna', 'Ayran']),
    ('2026-12-15'::date, 'kahvalti'::meal_kind, array['Sade Omlet', 'Patates Kızartması', 'Karışık Pizza', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-15'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Mısır Ç.', 'Lahmacun / Tavuk Izgara / Lahana Yaprak Sarma', 'Mantı', 'Salata']),
    ('2026-12-16'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Sosis Kızartma', 'Simit', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-16'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Tarhana Ç.', 'Sebzeli Tavuk / Tavuk Tantuni / Karışık Kızartma', 'Salçalı Makarna', 'Ayran']),
    ('2026-12-17'::date, 'kahvalti'::meal_kind, array['Peynirli Omlet', 'Patates Salatası', 'Karışık Pizza', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-17'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Köz Patlıcan Ç.', 'Etli Nohut / Kıymalı Yumurta', 'Pirinç Pilavı', 'Cevizli Kadayıf', 'Turşu']),
    ('2026-12-18'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Karışık Kızartma', 'Dereotlu Poğaça', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-18'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Sebze Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Peynirli Pide', 'Yoğurtlu Makarna', 'Ayran']),
    ('2026-12-19'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-19'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Domates Ç.', 'Köri Soslu Tavuk / Kaşarlı Sebzeli Pizza', 'Patates Kızartması', 'Ayran']),
    ('2026-12-20'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Pişi + Domates Salatalık', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-20'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Yüksük Ç.', 'Malatya Tava / Tavuk ...', 'Şehriyeli Bulgur ...', 'Ayran']),

    -- 4. Hafta (21 Aralık – 27 Aralık)
    ('2026-12-21'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Salçalı Sosis', 'Zeytinli/Peynirli Açma', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-21'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Düğün Ç.', 'Izgara Tavuk / Sebzeli Güveç', 'Pirinç Pilavı', 'Meyveli Yaş Pasta']),
    ('2026-12-22'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Patates Kızartması', 'Sade Kek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-22'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Sebze Ç.', 'Et Tantuni / Tavuk Tantuni / Karışık Dolma', 'Salçalı Makarna', 'Ayran']),
    ('2026-12-23'::date, 'kahvalti'::meal_kind, array['Menemen', 'Yöresel Sıcak Ürün', 'Simit', 'Krem Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-23'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Şehriye Ç.', 'Sebzeli Tavuk / Patatesli Köfte', 'Köri Soslu Makarna', 'Mercimek Köfte']),
    ('2026-12-24'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta + Domates Salatalık', 'Tahin Pekmez', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-24'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Köz Patlıcan Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Sebzeli Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu']),
    ('2026-12-25'::date, 'kahvalti'::meal_kind, array['Sade Omlet', 'Sosis Kızartma', 'Pankek + Sürülebilir Çikolata', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-25'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Yeşil Mercimek Erişte Ç.', 'Tavuk Fajita / Çiğköfte Dürüm', 'Salçalı Makarna', 'Yoğurtlu Semizotu']),
    ('2026-12-26'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Sade Poğaça + Bal Tereyağ', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-26'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Domates Ç.', 'Etli Kuru Fasulye / Karışık Kızartma', 'Pirinç Pilavı', 'Haydari']),
    ('2026-12-27'::date, 'kahvalti'::meal_kind, array['Peynirli Omlet', 'Patates Kızartması', 'Milföy Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-27'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç.', 'Orman Kebabı / Tavuk ...', 'Bulgur Pilavı', 'Revani']),

    -- 5. Hafta (28 Aralık – 31 Aralık)
    ('2026-12-28'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Sosis Kızartma', 'Dereotlu Poğaça', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-28'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Tarhana Ç.', 'Etli Nohut / Sebzeli Güveç', 'Pirinç Pilavı', 'Cevizli Baklava', 'Turşu']),
    ('2026-12-29'::date, 'kahvalti'::meal_kind, array['Sucuklu Omlet', 'Patates Kızartması', 'Pişi + Reçel', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-29'::date, 'aksam'::meal_kind,    array['Yayla Ç. / Yüksük Ç.', 'Et Sote / Tavuk Baget / D. Soslu Karışık Kızartma', 'Bulgur Pilavı', 'Sütlü İrmik Tatlısı']),
    ('2026-12-30'::date, 'kahvalti'::meal_kind, array['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Karışık Pizza', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-30'::date, 'aksam'::meal_kind,    array['Süzme Mercimek Ç. / Mısır Ç.', 'Tavuk Tantuni / Karışık Dolma', 'Yoğurtlu Makarna', 'Salata']),
    ('2026-12-31'::date, 'kahvalti'::meal_kind, array['Kaşarlı Omlet', 'Patates Kızartması', 'Peynirli/Ispanaklı Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı']),
    ('2026-12-31'::date, 'aksam'::meal_kind,    array['Ezogelin Ç. / Düğün Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Peynirli Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu'])
)
insert into public.meals (dormitory_id, meal_date, kind, items)
select d.id, r.meal_date, r.kind, r.items
from public.dormitories d
cross join raw_menu r
where d.is_active = true
on conflict (dormitory_id, meal_date, kind) do update
  set items = excluded.items;
