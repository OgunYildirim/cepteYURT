# Prompt 09 — İzole Yurt Memuru (Personel) Paneli (`StaffShell`)

- **Sıra:** 9 / 13
- **Bağımlılık:** `05-official-modules.md`, `06-laundry-module.md`
- **Hedef Dosyalar:** `lib/features/staff/staff_shell.dart`, `lib/features/staff/staff_tickets.dart`, `lib/features/staff/staff_announcements.dart`, `lib/features/staff/staff_meals.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **YALNIZCA `UserRole.staff` (Yurt Memuru)** rolü için tamamen izole edilmiş **3 sekmeli Yurt Memuru Paneli**’ni geliştir. Sistem yöneticisi veya öğrenci sosyal alanlarına ait HİÇBİR buton/sekme/yurt seçici burada bulunmamalıdır.

### 1. `StaffShell` (`staff_shell.dart`)
- Görsel kimlik: Lacivert-slate `#1E3A5F` `AppBar`, başlıkta sekme adı ve altında sabit `"Yurt Memuru Paneli • [Görevli Yurt Adı]"`.
- `me.dormitoryId == null` ise *"Hesabınıza henüz bir yurt atanmamış. Sistem yöneticisiyle iletişime geçin."* `EmptyState` göster.
- Sağ üstte: Bildirim zili + menü (`Yurt iletişim bilgilerini güncelle` diyaloğu: danışma telefonu, açık adres, en yakın durak; `Çıkış yap`).
- Alt menü (`NavigationBar`): **tam 3 sekme** (`Talepler`, `Duyuru & Tesis`, `Yemek & Kantin`).

### 2. Sekme 1 — Gelen Talepler (`staff_tickets.dart`)
- `dormId` parametresi alarak `t.dormitoryId == dormId` filtresi uygula (diğer yurtların talepleri kesinlikle görünmesin).
- Üstte 3 renkli özet kutusu: `Bekleyen` (`iletildi`), `İşlemde` (`inceleniyor` + `isleme_alindi`), `Çözüldü` (`cozuldu`).
- `ChipBar` durum grubu filtresi (`Hepsi`, `Bekleyen`, `İşlemde`, `Çözüldü`).
- Arama kutusu (oda no, öğrenci adı veya açıklama) + `Kategori` ve `Blok` dropdown filtreleri.
- Tıklanınca `TicketDetailScreen(ticket: t, staffView: true)` açılır; anonim şikayetlerde ad ve oda no boş (`Anonim`) görünür.

### 3. Sekme 2 — Duyuru & Tesis (`staff_announcements.dart`)
- Üstte `SegmentedButton`: **Duyurular** / **Çamaşır Makineleri**.
- **Duyurular:** `AnnouncementCard` + Düzenle/Kaldır menüsü + `AnnouncementFormScreen` (başlık, içerik, kategori, `Tüm Yurt` / seçili blok `FilterChip`, görsel ekleme, `Öne çıkar`, `Acil bildirim gönder`).
- **Çamaşır Makineleri (`_LaundryAdmin`):** 4 sütunlu ızgara; makineye dokununca onay diyaloğu ile `staffSetMachine(id, 'arizali' | 'bos')` çağrısı yapılır.

### 4. Sekme 3 — Yemek & Kantin (`staff_meals.dart`)
- Üstte 3’lü `SegmentedButton`: **Menü** / **Rapor & Talepler** / **Kantin**.
- **Menü:** Yaklaşan menü listesi, düzenle/sil ve `MealFormScreen` (tarih, kahvaltı/akşam, her satıra 1 çeşit, kalori, not — `upsert`).
- **Rapor & Talepler:** Son öğünlerin ortalama yıldız puanı, `Yemekhaneden / Dışarıdan` katılım barı ve `MealRequestsTab(staff: true)` (en çok destek alan talepler salt-okunur).
- **Kantin:** `CanteenList` + ürün ekle/düzenle/sil diyaloğu.
````
