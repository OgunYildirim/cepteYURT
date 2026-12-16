# 07 — Ekran Haritası ve Navigasyon Akışları

## 1. Rol Bazlı Üst Düzey Navigasyon

```mermaid
flowchart TD
  Start["Uygulama Açılışı\n(CepteYurtApp → AuthGate)"]
  Start -->|"Oturum Yok"| Login["LoginScreen\n(Öğrenci .edu.tr + OTP)"]
  Login -->|"Personel / Yönetici Girişi"| SLogin["StaffLoginScreen\n(Davetli Kurumsal Giriş)"]
  Start -->|"role=student & profil eksik"| Setup["ProfileSetupScreen\n(Zorunlu Kurulum)"]
  Start -->|"role=student & profil tam"| Student["StudentShell\n(4 Sekme)"]
  Start -->|"role=staff"| Staff["StaffShell\n(3 Sekme — Sosyal Alan Yok)"]
  Start -->|"role=admin"| Admin["AdminShell\n(4 Sekme — Merkezi Yönetim)"]

  Student --> S1["Ana Sayfa"]
  Student --> S2["Hizmetler (18 Kart)"]
  Student --> S3["Öğrenci Meydanı (8 Alan)"]
  Student --> S4["Profil & Taleplerim"]

  Staff --> ST1["Gelen Talepler"]
  Staff --> ST2["Duyuru & Tesis"]
  Staff --> ST3["Yemek & Kantin"]

  Admin --> A1["Genel Bakış & İstatistik"]
  Admin --> A2["Yurtlar & Kapasite"]
  Admin --> A3["Kullanıcı & Yetki"]
  Admin --> A4["Moderasyon & Raporlar"]
```

---

## 2. Tam Ekran Envanteri (28 Benzersiz Ekran / Görünüm)

### A. Kimlik Doğrulama ve Kurulum (3 Ekran)
1. `LoginScreen` — Öğrenci `.edu.tr` + OTP giriş/kayıt *(Demo geçiş kartı sadece yapılandırma yokken)*
2. `StaffLoginScreen` — Yurt Memuru ve Yönetici için izole kurumsal giriş
3. `ProfileSetupScreen` — İlk kurulum ve profil düzenleme (`edit: true/false`)

### B. Öğrenci Ana Sekmeleri (4 Ekran)
4. `HomeScreen` — Karşılama, acil slider, canlı çamaşır/ring özeti, günün yemeği, 4 pinli kısayol, son duyurular
5. `ServicesScreen` — Aranabilir, 3 gruplu 18 modül ızgarası ve pinleme
6. `SquareScreen` — 8 sosyal alanı birleştiren sekmeli meydan (`Memura Kapalı` rozetli)
7. `ProfileScreen` — Dijital Öğrenci Kartı, talepler özeti, hareketlerim, tema ve bildirim anahtarları

### C. Resmi Yurt Modülleri (8 Ekran)
8. `AnnouncementsScreen` — Kategori filtreli duyuru arşivi
9. `AnnouncementDetailScreen` — Görsel ve tam duyuru metni
10. `DormLocationsScreen` — 7 yurdun adresi, kopyala/harita/paylaş/ara aksiyonları
11. `MealsScreen` — 7 günlük menü, kalori, 1–5 yıldız oy, canlı katılım yüzdesi, `+1` destekli talep sekmesi
12. `TicketFormScreen` — Fotoğraflı Arıza (`ariza`) ve Anonim Şikayet (`sikayet`) formu
13. `MyTicketsScreen` — Öğrencinin tüm biletleri
14. `TicketDetailScreen` — 4 aşamalı zaman çizelgesi, fotoğraf önizleme, öğrenci ek notu / memur yanıt paneli
15. `TransportScreen` — Hafta içi / hafta sonu sefer saatleri ve kalan süre
16. `CanteenScreen` — Salt-okunur kategorili kantin fiyat listesi

### D. Öğrenci Meydanı, Sohbet ve Kişisel Araçlar (10 Ekran)
17. `LaundryScreen` — 1–17 canlı geri sayım ızgarası, filtre ve süre seçme bottom sheet
18. `SwapScreen` — Cinsiyet filtreli becayiş listesi ve filtre menüsü
19. `SwapDetailScreen` — İlan detayı, talep gönderme ve raporlama
20. `SwapFormScreen` — Çoklu hedef yurtlu becayiş ilanı oluşturma
21. `MySwapScreen` — Aktif ilan + otomatik çapraz eşleşmeler + arşivleme
22. `SwapRequestsScreen` — Gelen / Giden talepler, onay, sohbet ve *"Eşleşme Tamamlandı"*
23. `PostsScreen` / `PostDetailScreen` / `PostFormScreen` / `MyPostsScreen` — 7 ilan türünü (`second_hand`, `ride`, `group_order`, `borrow`, `cargo`, `game`, `skill`) tek yapıdan yöneten ekran ailesi
24. `ConversationsScreen` & `ChatScreen` — Gerçek zamanlı birebir ve grup sohbeti
25. `PlacesScreen` — Etiket filtreli, oylamalı Malatya mekan önerileri ve ekleme formu
26. `LeaveScreen` — Yıllık izin sayacı, son giriş saati hatırlatıcısı ve kişisel notlar
27. `NotificationsScreen` — Okundu/okunmadı ayrımıyla bildirim merkezi

### E. Yurt Memuru ve Sistem Yöneticisi Panelleri (2 Ayrı Shell, 7+ Alt Ekran)
28. `StaffShell` → `StaffTicketsTab`, `StaffAnnouncementsTab` (`AnnouncementFormScreen`, `_LaundryAdmin`), `StaffMealsTab` (`MealFormScreen`, `_ReportAndRequests`, `_CanteenAdmin`)
29. `AdminShell` → `_AdminOverviewTab`, `_AdminDormsTab`, `_AdminUsersTab` (Kullanıcı & Rol + `staff_invites`), `_AdminModerationTab`

> **Kriter Notu:** İstenen minimum 15 farklı ekran gereksinimi, bu projede rol ayrımına uygun **28+ benzersiz ekran/alt görünüm** ile fazlasıyla karşılanmaktadır.
