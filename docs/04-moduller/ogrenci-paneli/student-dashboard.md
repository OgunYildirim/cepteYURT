# Modül: Öğrenci Ana Sayfa, Hizmetler ve Meydan (`student-dashboard`)

- **Amaç:** Öğrenciye tek bakışta acil duyuruları, canlı çamaşırhane/ring durumunu, günün yemeğini ve en sık kullandığı 4 hizmet kısayolunu sunmak; tüm 18 modülü düzenli şekilde gruplamak.
- **İlgili Dosyalar:** `lib/features/shell/student_shell.dart`, `lib/features/home/home_screen.dart`, `lib/features/services/services_screen.dart`, `lib/features/modules.dart`, `lib/features/square/square_screen.dart`.
- **Veri Modelleri:** `ModuleDef`, `ModuleGroup`, `Announcement`, `Meal`, `LaundryMachine`, `TransportRoute`, `Profile`.
- **İş Kuralları:**
  1. `StudentShell` 4 sekme içerir: *Ana Sayfa*, *Hizmetler*, *Meydan*, *Profil*.
  2. `HomeScreen` bileşen sırası: (1) Karşılama kartı (`Doğrulanmış` rozeti, yurt • blok • oda, bildirim zili), (2) Acil/öne çıkan duyuru slider’ı, (3) Canlı Çamaşırhane & Ring özet satırı, (4) Saate göre değişen Günün Yemeği kartı (`<10` kahvaltı, `10–21` akşam, `>=21` yarının kahvaltısı), (5) Sabitlenen en fazla 4 kısayol, (6) Son Duyurular yatay akışı.
  3. `ServicesScreen` 18 kartı 3 grupta (`Resmi Yurt İşlemleri`, `Öğrenci Meydanı`, `Kişisel Araçlar`) listeler, metin araması yapar ve en fazla 4 modülü `profiles.pinned_modules` alanına sabitler.
  4. `SquareScreen` `"Memura Kapalı"` rozeti ile 8 sosyal alanı sekmeli yapıda sunar.
- **Test Senaryoları:** 5. kart pinlenmeye çalışıldığında uyarı verilmeli; arama kutusu büyük/küçük harf duyarsız filtrelemeli; alt menü sekmeleri arasında state korunmalı (`IndexedStack`).
