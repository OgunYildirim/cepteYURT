# Prompt 16 — Aura Tasarım Sistemi, Açılış Animasyonu, Mezat UX, Sohbet, Yemek Menüsü ve Yurt Konum Güncellemeleri

- **Sıra:** 16
- **Bağımlılık:** `04-student-shell-home-services.md`, `05-official-modules.md`, `07-swap-and-community-modules.md`
- **Hedef Dosyalar:** `lib/core/aura_header.dart`, `lib/core/app_i18n.dart`, `lib/features/auth/motion/opening_splash_overlay.dart`, `lib/features/profile/appearance_screen.dart`, `lib/features/modules/dorm_locations_screen.dart`, `lib/features/modules/meals_screen.dart`, `lib/features/modules/mezat_screens.dart`, `lib/features/modules/chat_screens.dart`, `lib/features/modules.dart`, `lib/features/square/square_screen.dart`, `lib/main.dart`, `supabase/migrations/0006_real_dorms_and_editable_ratings.sql`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak uygulamanın görsel kimliğini, açılış akışını, yurt verilerini, yemek puanlamasını, mezat ve sohbet deneyimini profesyonel son kullanıcı seviyesine yükselt.

### 1. Marka, Aura Başlıkları ve Her Açılışta Splash Animasyonu
- `assets/images/logo.png` kurumsal logosunu uygulama içi başlıklara, Web/Android başlatıcı ikonlarına ve `supabase/email_templates/*.html` şablonlarına entegre et.
- `lib/core/aura_header.dart`: `appearanceProvider.seedColor` ile uyumlu 4 farklı üst başlık geometrisi (`leftSweep`, `rightSwoop`, `centerArch`, `diagonalGlow`) oluştur ve tüm ana ekranlarda (`HomeScreen`, `ServicesScreen`, `SquareScreen`, `ProfileScreen`) farklı stillerde kullan.
- `lib/features/auth/motion/opening_splash_overlay.dart` + `main.dart`: Kayıtlı oturumu açık olan kullanıcı uygulamayı kapatıp tekrar açtığında dahi ana sayfaya geçmeden önce **`CepteYurtOpeningOverlay`** açılış animasyonuyla karşılanmalı.
- `StudentShell`: Ortada hızlı erişim menülü **`NotchDock`** (`BottomAppBar` + `CircularNotchedRectangle`) ve `AppearanceScreen` (5 tema rengi, açık/koyu mod, 4 yazı ölçeği, 3 köşe stili, TR/EN dil seçici) ekle; tüm tema kombinasyonlarında metin kontrastını (`_contrastOn`) koru.

### 2. Yurt Konum & Adresler — Gerçek Malatya Koordinatları & Sürükle-Sırala
- `DormLocationsScreen` (`lib/features/modules/dorm_locations_screen.dart`):
  - `ReorderableListView.builder` (`onReorderItem`) + `ReorderableDelayedDragStartListener` kullanarak kullanıcıların yurt kartlarına basılı tutup sıralamayı değiştirmesini ve tercihi `SharedPreferences` (`dorm_locations_order_v1`) içinde kalıcı saklamasını sağla.
  - `Ek bilgiler` açılır bölümünden statik `"En yakın otobüs / trambüs durağı"` satırını kaldır; yalnızca tıklanabilir iletişim numarası kalsın (gelecek işlevsel alan için onaylı yapı bırak).
- Tüm 7 Malatya KYK yurdunun doğrulanmış gerçek adres ve GPS koordinatlarını (`demo_backend.dart`, `seed.sql`, `full_setup.sql`, `0006_real_dorms_and_editable_ratings.sql`) şu değerlerle güncelle:
  - `Eşref Bitlis Kız`: `Bulgurlu Mah. Cuma Sok. No: 12-14`, `38.3455, 38.4162`, `0422 502 09 94`
  - `Malatya Kız`: `Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7`, `38.3349, 38.4308`, `0422 341 05 08`
  - `Gözde Kız`: `Orduzu Mah. Kanyon Cad. Beydağı Öğrenci Yurdu Müdürlüğü Blok No: 17/1`, `38.3506, 38.3686`
  - `İlhan Akıncı Kız`: `Üniversite Mah. Elazığ Bulvarı No: 5 (Kampüs Doğu)`, `38.3295, 38.4502`, `0422 503 00 71`
  - `Beydağı A Blok Erkek`: `Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (A Blok)`, `38.3494, 38.3665`, `0422 371 16 71`
  - `Beydağı B Blok Erkek`: `Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (B Blok)`, `38.3495, 38.3677`, `0422 371 16 71`
  - `Battalgazi Erkek`: `Bulgurlu Mah. Elazığ Bulvarı No: 83/5`, `38.3476, 38.4052`, `0422 311 11 45`

### 3. Yemek Menüsü & Düzenlenebilir Puanlama (`meals_screen.dart`, `repos.dart`)
- Öğrenci `MealsScreen` içinden **`Talep – İstek`** sekmesini ve `TabBar`’ı kaldır; modül başlığını **`Yemek Menüsü`** yap (`MealRequestsTab` yalnızca memur tarafında `StaffMealsTab` için kalabilir).
- `Puanla` yıldızlarını ilk oydan sonra kilitleme; öğrenci aynı öğüne verdiği 1–5 yıldızı sonradan değiştirip güncelleyebilsin (`CoreRepo.rateMeal` hem `DemoBackend` ortalamasını doğru güncellesin hem Supabase’de `.upsert(..., onConflict: 'meal_id,user_id')` kullansın; `meal_ratings` için `ratings_own_update` RLS politikasını ekle).

### 4. Modül Konsolidasyonu, Mezat UX & Sohbet Sadeleştirmesi
- `modules.dart`: `Ulaşım & Ring Saatleri` adını **`Ulaşım Saatleri`** yap; **`İkinci El & Eşya Devri`** modülünü katalogdan ve `SquareScreen` sekmelerinden (`length: 9`) kaldırıp eşya alım-satım/kiralamayı tek çatı altında **Mezat**’ta topla.
- `MezatScreen`: Üstteki karmaşık yatay kategori chip dizisini kaldır; yerine tek satırda **arama kutusu + `Filtre` kategori alt penceresi butonu** ve altında sade **`Tümü / Satılık / Kiralık`** `SegmentedButton` koy. Listeyi fotoğraflı/ikonlu kompakt kartlarla çiz.
- `MezatFormScreen` (**İlan Ver**): Modern ve kullanıcı dostu 4 ayrı bölüm kartı tasarla: (1) Görsel `Satılık` / `Kiralık` kutucukları + Kategori, (2) Başlık & Açıklama, (3) Fiyat (`₺`) + hızlı fiyat çipleri (`0 ₺`..`500 ₺`) + Kiralık periyot seçimi + 3’lü görsel ekleme alanı, (4) Gizli Telefon Doğrulaması güvence kartı.
- `ChatScreen`: Üst `AppBar`’daki sade `"İlan"` metin butonunu kaldır; mesaj alanının üstündeki şık **`İlana Git →`** kartını koru. Sağ üstte görünür **`Şikayet Et`** bayrak ikonu ve `⋮` güvenlik menüsünde **`İlanı Şikayet Et`**, **`Kullanıcıyı / Sohbeti Şikayet Et`** ve **`Kullanıcıyı Engelle`** aksiyonlarını sun.
````
