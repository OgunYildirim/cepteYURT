/// Aylık yemek menüsü verisi.
///
/// Yeni bir ay eklemek için aynı formatta yeni bir liste tanımlayıp
/// [allMonthlyMenus] içine eklemeniz yeterlidir.
/// Canlı Supabase veritabanına toplu yükleme için `supabase/december_2026_meals.sql`
/// dosyası kullanılabilir; memurlar ayrıca `Yemek & Kantin > Menü Gir` ekranından
/// tek tek gün ekleyip düzenleyebilir.
class MonthlyMenuDay {
  const MonthlyMenuDay({
    required this.date,
    required this.breakfast,
    required this.dinner,
  });

  final DateTime date;
  final List<String> breakfast;
  final List<String> dinner;
}

/// Aralık 2026 (1.12.2026 – 31.12.2026) — 31 gün, kahvaltı + akşam yemeği.
final List<MonthlyMenuDay> december2026Menu = [
  // 1. Hafta (1 Aralık – 6 Aralık)
  MonthlyMenuDay(
    date: DateTime(2026, 12, 1),
    breakfast: ['Kaşarlı Omlet', 'Sosis Kızartma', 'Dereotlu Poğaça', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Ayran Aşı Ç.', 'Tavuk Baget / Çiğköfte Dürüm', 'Köri Soslu Makarna', 'Salata'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 2),
    breakfast: ['Haşlanmış Yumurta', 'Patates Kızartması', 'Simit', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Domates Ç.', 'Et Tantuni / Tavuk Tantuni / Patatesli Köfte', 'Salçalı Makarna', 'Ayran', 'Turşu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 3),
    breakfast: ['Sucuklu Omlet', 'Mevsim Sebzeleri Söğüş', 'Milföy Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Sebze Ç.', 'Lahmacun / Tavuk Pide / Lahana Yaprak Sarma', 'Mantı', 'Salata'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 4),
    breakfast: ['Haşlanmış Yumurta', 'Patates Kızartması', 'Karışık Pizza', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Köz Patlıcan Ç.', 'Et Fajita / Tavuk Fajita / Karnabahar Graten', 'Şehriyeli Bulgur Pilavı', 'Patates Salatası'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 5),
    breakfast: ['Peynirli Omlet', 'Karışık Kızartma', 'Pişi (3 adet)', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Klasik Ç.', 'Etli Nohut / Kıymalı Yumurta', 'Pirinç Pilavı', 'Cevizli Baklava'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 6),
    breakfast: ['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / ...', 'Piliç Topkapı / Sebzeli ...', 'Bulgur Pilavı', 'Browni'],
  ),

  // 2. Hafta (7 Aralık – 13 Aralık)
  MonthlyMenuDay(
    date: DateTime(2026, 12, 7),
    breakfast: ['Sade Omlet', 'Patates Salatası', 'Zeytinli/Peynirli Açma', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Havuç Ç.', 'Orman Kebabı / Tavuk Sote / Bezelye veya Barbunya', 'Pirinç Pilavı', 'Mercimek Köfte'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 8),
    breakfast: ['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Pankek + Bal-Tereyağ', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Sebze Ç.', 'Tavuk Tantuni / Çiğköfte Dürüm', 'Salçalı Makarna', 'Haydari'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 9),
    breakfast: ['Menemen', 'Patates Kızartması', 'Milföy Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Tarhana Ç.', 'Taş Kebabı / Tavuk Şiş / Sebzeli Karışık Kızartma', 'Bulgur Pilavı', 'Turşu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 10),
    breakfast: ['Haşlanmış Yumurta', 'Salçalı Sosis', 'Sade Poğaça', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Düğün Ç.', 'Tavuk Baget / Biber Dolma', 'Yoğurtlu Makarna', 'Salata'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 11),
    breakfast: ['Kaşarlı Omlet', 'Haşlanmış Yumurtalı Patates Salatası', 'Simit', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Domates Ç.', 'Et Burger / Tavuk Burger / Peynirli Kaşarlı Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 12),
    breakfast: ['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Krem Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Sebze Ç.', 'Tavuk Sote / Kaşarlı Sebzeli Pizza', 'Köri Soslu Makarna', 'Salata'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 13),
    breakfast: ['Sucuklu Omlet', 'Patates Kızartması', 'Milföy Börek', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Tarhana ...', 'Etli Kuru Fasulye / ...', 'Pirinç Pilavı', 'Yoğurt'],
  ),

  // 3. Hafta (14 Aralık – 20 Aralık)
  MonthlyMenuDay(
    date: DateTime(2026, 12, 14),
    breakfast: ['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Sade Poğaça + Reçel', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Şehriye Ç.', 'Tavuk Tantuni / Çiğköfte Dürüm', 'Salçalı Makarna', 'Ayran'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 15),
    breakfast: ['Sade Omlet', 'Patates Kızartması', 'Karışık Pizza', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Mısır Ç.', 'Lahmacun / Tavuk Izgara / Lahana Yaprak Sarma', 'Mantı', 'Salata'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 16),
    breakfast: ['Haşlanmış Yumurta', 'Sosis Kızartma', 'Simit', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Tarhana Ç.', 'Sebzeli Tavuk / Tavuk Tantuni / Karışık Kızartma', 'Salçalı Makarna', 'Ayran'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 17),
    breakfast: ['Peynirli Omlet', 'Patates Salatası', 'Karışık Pizza', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Köz Patlıcan Ç.', 'Etli Nohut / Kıymalı Yumurta', 'Pirinç Pilavı', 'Cevizli Kadayıf', 'Turşu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 18),
    breakfast: ['Haşlanmış Yumurta', 'Karışık Kızartma', 'Dereotlu Poğaça', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Sebze Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Peynirli Pide', 'Yoğurtlu Makarna', 'Ayran'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 19),
    breakfast: ['Sucuklu Omlet', 'Yöresel Sıcak Ürün', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Domates Ç.', 'Köri Soslu Tavuk / Kaşarlı Sebzeli Pizza', 'Patates Kızartması', 'Ayran'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 20),
    breakfast: ['Haşlanmış Yumurta', 'Patates Kızartması', 'Pişi + Domates Salatalık', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Yüksük Ç.', 'Malatya Tava / Tavuk ...', 'Şehriyeli Bulgur ...', 'Ayran'],
  ),

  // 4. Hafta (21 Aralık – 27 Aralık)
  MonthlyMenuDay(
    date: DateTime(2026, 12, 21),
    breakfast: ['Kaşarlı Omlet', 'Salçalı Sosis', 'Zeytinli/Peynirli Açma', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Düğün Ç.', 'Izgara Tavuk / Sebzeli Güveç', 'Pirinç Pilavı', 'Meyveli Yaş Pasta'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 22),
    breakfast: ['Haşlanmış Yumurta', 'Patates Kızartması', 'Sade Kek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Sebze Ç.', 'Et Tantuni / Tavuk Tantuni / Karışık Dolma', 'Salçalı Makarna', 'Ayran'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 23),
    breakfast: ['Menemen', 'Yöresel Sıcak Ürün', 'Simit', 'Krem Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Şehriye Ç.', 'Sebzeli Tavuk / Patatesli Köfte', 'Köri Soslu Makarna', 'Mercimek Köfte'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 24),
    breakfast: ['Haşlanmış Yumurta + Domates Salatalık', 'Tahin Pekmez', 'Peynirli/Ispanaklı Börek', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Köz Patlıcan Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Sebzeli Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 25),
    breakfast: ['Sade Omlet', 'Sosis Kızartma', 'Pankek + Sürülebilir Çikolata', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Yeşil Mercimek Erişte Ç.', 'Tavuk Fajita / Çiğköfte Dürüm', 'Salçalı Makarna', 'Yoğurtlu Semizotu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 26),
    breakfast: ['Haşlanmış Yumurta', 'Mevsim Sebzeleri Söğüş', 'Sade Poğaça + Bal Tereyağ', 'Kaşar Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Domates Ç.', 'Etli Kuru Fasulye / Karışık Kızartma', 'Pirinç Pilavı', 'Haydari'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 27),
    breakfast: ['Peynirli Omlet', 'Patates Kızartması', 'Milföy Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç.', 'Orman Kebabı / Tavuk ...', 'Bulgur Pilavı', 'Revani'],
  ),

  // 5. Hafta (28 Aralık – 31 Aralık)
  MonthlyMenuDay(
    date: DateTime(2026, 12, 28),
    breakfast: ['Haşlanmış Yumurta', 'Sosis Kızartma', 'Dereotlu Poğaça', 'Yöresel Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Tarhana Ç.', 'Etli Nohut / Sebzeli Güveç', 'Pirinç Pilavı', 'Cevizli Baklava', 'Turşu'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 29),
    breakfast: ['Sucuklu Omlet', 'Patates Kızartması', 'Pişi + Reçel', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Yayla Ç. / Yüksük Ç.', 'Et Sote / Tavuk Baget / D. Soslu Karışık Kızartma', 'Bulgur Pilavı', 'Sütlü İrmik Tatlısı'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 30),
    breakfast: ['Haşlanmış Yumurta', 'Yöresel Sıcak Ürün', 'Karışık Pizza', 'Labne Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Süzme Mercimek Ç. / Mısır Ç.', 'Tavuk Tantuni / Karışık Dolma', 'Yoğurtlu Makarna', 'Salata'],
  ),
  MonthlyMenuDay(
    date: DateTime(2026, 12, 31),
    breakfast: ['Kaşarlı Omlet', 'Patates Kızartması', 'Peynirli/Ispanaklı Börek', 'Beyaz Peynir', 'Zeytin', 'Çay/Bitki Çayı'],
    dinner: ['Ezogelin Ç. / Düğün Ç.', 'Et Burger / Tavuk Burger / Kaşarlı Peynirli Pide', 'Patates Kızartması', 'Ayran veya Meyve Suyu'],
  ),
];

/// Tüm kayıtlı aylık menüler.
final List<MonthlyMenuDay> allMonthlyMenus = [
  ...december2026Menu,
];
