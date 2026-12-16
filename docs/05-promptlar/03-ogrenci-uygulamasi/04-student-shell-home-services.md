# Prompt 04 — Öğrenci Kabuğu, Ana Sayfa, Hizmetler Kataloğu, Meydan ve Profil

- **Sıra:** 4 / 13
- **Bağımlılık:** `03-authentication-and-roles.md`
- **Hedef Dosyalar:** `lib/features/modules.dart`, `lib/features/shell/student_shell.dart`, `lib/features/home/home_screen.dart`, `lib/features/services/services_screen.dart`, `lib/features/square/square_screen.dart`, `lib/features/profile/profile_screen.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** öğrencisinin ana navigasyon yapısını (`StudentShell`) ve 4 temel sekmesini geliştir.

### 1. `lib/features/modules.dart` — 18 Modül Kayıt Defteri
`ModuleGroup { official, square, personal }` ve `ModuleDef { id, title, subtitle, icon, color, group, builder, open(context) }` yapısında şu **18 modülü** tanımla:
- **Resmi Yurt İşlemleri (7):** `dorm_locations`, `meals`, `fault`, `complaint`, `announcements`, `transport`, `canteen`.
- **Öğrenci Meydanı (10):** `swap`, `second_hand`, `ride`, `group_order`, `borrow`, `cargo`, `laundry`, `game`, `skill`, `places`.
- **Kişisel (1):** `leave`.
- Yardımcı: `moduleById(String id)`.

### 2. `StudentShell` (`lib/features/shell/student_shell.dart`)
- `IndexedStack` + Material 3 `NavigationBar` (4 sekme): `Ana Sayfa`, `Hizmetler`, `Meydan`, `Profil`.
- `initialIndex` opsiyonel parametresi desteklesin.

### 3. `HomeScreen` (`lib/features/home/home_screen.dart`)
`RefreshIndicator` içinde sırasıyla şu bileşenleri oluştur:
1. **Üst Karşılama Kartı:** Gradient baş harf avatarı (dokununca Profil sekmesine gider), `"Hoş geldin, [Ad]"` + `VerifiedBadge`, altında `[Yurt Adı] • [Blok] • Oda [No]`, sağda canlı okunmamış rozetli bildirim zili (`_BellButton`).
2. **Öne Çıkanlar Slider (`PageView`):** Acil (kırmızı gradient) veya öne çıkan (teal gradient) duyurular, noktalı indikatör, dokununca `AnnouncementDetailScreen`.
3. **Canlı Yurt Durum Şeridi:** Yan yana 2 kart — *Çamaşırhane* (`14/17 makine boş` canlı sayı) ve *Ring & Ulaşım* (`Sonraki: HH:mm`).
4. **Günün Menüsü Özet Şeridi:** Saat `< 10` ise kahvaltı, `10–21` ise akşam yemeği, `>= 21` ise yarının kahvaltısını otomatik gösterir; kalori rozeti ve ilk 4 çeşit listelenir.
5. **Sabitlenen Kısayollar:** Kullanıcının pinlediği en fazla 4 modülün ikonlu hızlı erişim şeridi. Boşsa pinleme ipucu kartı.
6. **Son Duyurular Akışı:** Yatay `ListView` (`width: 248`) kartları ve `"Tüm duyurular"` bağlantısı.

### 4. `ServicesScreen` (`lib/features/services/services_screen.dart`)
- Üstte `X/4 Sabitli` rozeti ve anlık arama `TextField` (`Hizmet veya modül ara…`).
- 2 sütunlu `SliverGrid` kartlar; her kartta modül ikonu, erişim rozeti (`Resmi` / `Bilgi` / `Öğrenci` / `Kişisel`), başlık, alt başlık ve sağ üstte `pin` butonu.
- 5. kart pinlenmek istenirse `"Ana sayfaya en fazla 4 kart sabitleyebilirsin."` uyarısı ver; `coreRepo.setPinned(pinned)` ile kaydet.

### 5. `SquareScreen` (`lib/features/square/square_screen.dart`)
- Başlık altında *"Yalnızca doğrulanmış öğrencilere açık sosyal alan"*, sağ üstte `Sohbetlerim` ikonu ve **`Memura Kapalı`** kilit rozeti.
- 8 kaydırılabilir sekme: `Becayiş (Nakil)`, `İkinci El`, `Yol Arkadaşı`, `Ortak Sipariş`, `Ödünç & Acil`, `Kargo`, `Oyun & Spor`, `Yetenek & Mekan` (içinde `SegmentedButton` ile Yetenek / Mekan geçişi).

### 6. `ProfileScreen` (`lib/features/profile/profile_screen.dart`)
- Üstte Açık/Koyu tema değiştirme ikonu ve profil düzenleme butonu (`ProfileSetupScreen(edit: true)`).
- Gradient **Dijital Öğrenci Kartı**: `Doğrulanmış (.edu.tr)` rozeti, ad soyad, e-posta, bölüm/sınıf, yurt/blok/oda.
- **Taleplerim** özeti (son 3 bilet + `Tümü`).
- **Hareketlerim:** Aktif Becayiş İlanım, Gelen/Giden Eşleşme Talepleri, İlanlarım, Sohbetlerim, Bildirimler, İzin Sayacı & Notlarım.
- **Bildirim Tercihleri:** 4 `SwitchListTile` (`announcements`, `tickets`, `swaps`, `meal_reminder`).
- En altta onaylı **Çıkış Yap** butonu.
````
