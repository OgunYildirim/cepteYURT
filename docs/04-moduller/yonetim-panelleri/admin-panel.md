# Modül: Sistem Yöneticisi Paneli (`admin-panel`)

- **Amaç:** Sistem yöneticisinin tüm 7 Malatya yurdunu, kullanıcı rollerini, personel davetlerini, talep istatistiklerini ve topluluk moderasyonunu merkezi tek panelden yönetmesini sağlamak.
- **İlgili Dosyalar:** `lib/features/admin/admin_shell.dart`.
- **Veritabanı Nesneleri:** `dormitories`, `dorm_blocks`, `staff_invites`, `profiles`, `tickets`, `admin_ticket_stats`, `reports`, `community_posts`, `swap_listings`, `places`.
- **Ekran ve Sekme Yapısı (Tam 4 Sekme, `#1C1917` Antrasit + Kayısı Tema):**
  1. **Genel Bakış (`_AdminOverviewTab`):** 7 yurt özeti (Toplam Talep, Arıza, Şikayet, Çözüm %, Yurt Sayısı, Kayıtlı Kişi, Açık Rapor), yurt bazlı talep dağılım listesi ve son gelen 5 talep.
  2. **Yurtlar (`_AdminDormsTab`):** 7 yurdun listesi, yeni yurt ekleme (`createDorm`), yurt adı/adres/koordinat/telefon/durak/çamaşır makinesi sayısı düzenleme (`updateDormAdmin`).
  3. **Yetki & Rol (`_AdminUsersTab`):** Rol filtreli (`Tümü / Öğrenci / Yurt Memuru / Yönetici`) kullanıcı listesi, rol değiştirme / bağlı yurt değiştirme / hesap engelleme (`adminUpdateUser`), ayrıca `staff_invites` sekmesiyle kurumsal personel daveti ekleme/silme.
  4. **Moderasyon (`_AdminModerationTab`):** `reports` tablosundaki açık şikayetleri inceleyip *"İlanı Kaldır"* (`status='removed'`) veya *"Sorun Yok (Kapat)"* (`status='dismissed'`) kararı verme.
- **Güvenlik:** Yalnızca `is_admin() == true` olan hesaplar `AdminShell`’e yönlenir ve ilgili veritabanı tablolarında yazma iznine sahiptir.
- **Test Senaryoları:** `AdminShell` 4 sekme göstermeli; `Yurtlar` sekmesinde 6 güncel yurt adı tam ve eksiksiz görünmeli; yeni davet eklenince davet listesinde belirmeli.
