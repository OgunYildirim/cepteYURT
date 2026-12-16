# Modül: Yurt Memuru Paneli (`staff-panel`)

- **Amaç:** Yurt memurunun yalnızca görevli olduğu yurda ait resmi operasyonel yükü (arıza/şikayet yanıtı, blok hedefli duyuru, arızalı çamaşır makinesi, yemek menüsü/raporları ve kantin fiyatları) sosyal alanlardan tamamen izole olarak yönetmesini sağlamak.
- **İlgili Dosyalar:** `lib/features/staff/staff_shell.dart`, `lib/features/staff/staff_tickets.dart`, `lib/features/staff/staff_announcements.dart`, `lib/features/staff/staff_meals.dart`.
- **Veritabanı Nesneleri:** `staff_tickets`, `staff_ticket_events`, `staff_respond_ticket`, `announcements`, `laundry_machines`, `staff_set_machine_status`, `meals`, `meal_stats`, `meal_request_view`, `canteen_items`, `dormitories` (iletişim alanları).
- **Ekran ve Sekme Yapısı (Tam 3 Sekme, `#1E3A5F` Lacivert-Slate Tema):**
  1. **Gelen Talepler (`StaffTicketsTab`):** `dormitoryId` ile sıkı filtrelenmiş biletler; Bekleyen/İşlemde/Çözüldü sayaç kartları, durum çipleri, oda/ad/açıklama arama kutusu, kategori & blok dropdown filtreleri; `TicketDetailScreen(staffView: true)` üzerinden durum güncelleme ve yanıt.
  2. **Duyuru & Tesis (`StaffAnnouncementsTab`):** Tüm yurt veya seçili blok hedefli görselli/acil duyuru CRUD + 1–N çamaşır makinelerini tek dokunuşla `Arızalı ↔ Boş` işaretleme.
  3. **Yemek & Kantin (`StaffMealsTab`):** Günlük/haftalık menü CRUD, geçmiş öğün puan & katılım oranı raporu, en çok destek alan menü talepleri ve kantin fiyat listesi CRUD.
  4. **Yurt İletişim Güncelleme:** Sağ üst menüden telefon, adres ve en yakın durak düzenleme.
- **İzolasyon Kuralı:** `StaffShell` içinde yönetici sekmesi (`Yetki & Rol`, `Moderasyon`), yurt değiştirme seçicisi veya öğrenci sosyal sekmesi **bulunmaz**.
- **Test Senaryoları:** `StaffShell` 3 sekme göstermeli, `Yetki & Rol` metni görünmemeli; anonim şikayette `Anonim` etiketi görünmeli ve ad/oda boş olmalıdır.
