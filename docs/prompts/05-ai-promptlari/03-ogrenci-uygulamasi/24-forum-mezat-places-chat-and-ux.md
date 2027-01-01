# Prompt 24 — Forum, Mezat, Mekan, Yemek & Sohbet UX / Moderasyon Revizeleri (`0021`)

## Bağlam
Öğrenci Meydanı, Yemek Menüsü, Yurt Konumları ve Sohbetlerim ekranlarında kullanıcı deneyimi sadeleştirildi; 3 seviyeli yurt görünürlüğü (`Tümü`, `Kız/Erkek Yurtları`, `Yurdum`), Instagram tarzı forum yanıtları ve canlı okunmamış sohbet takibi eklendi.

## Prompt
```text
Aşağıdaki modül ve arayüz geliştirmelerini mevcut cepteYURT mimarisine uygun olarak uygula:

1. **Yemek Menüsü & Kaldırılan Araçlar:**
   - `MealsScreen` tarih kutularını karanlık mod ve seçili tema rengiyle (`colorScheme`) tam uyumlu hale getir.
   - `İzin Sayacı & Notlarım` ve `Sabitlenen Kısayollar` özelliklerini Ana Sayfa, Hizmetler, Profil ve Sol Menüden kaldır.

2. **Toplu Forum & Mezat 3 Seviyeli Görünürlük (`0021_gender_dorm_visibility.sql`):**
   - `forum_topics` ve `mezat_items` tablolarına `visibility` (`all`, `female_dorms`, `male_dorms`, `dorm`) sütunu, indeksler ve `can_view_dorm_scope` RLS politikaları ekle.
   - Forum ve Mezat ilan oluşturma ekranlarında "Kimler Görebilsin?" (`Tümü` / `Kız-Erkek Yurtları` / `Yurdum`) seçeneğini ve her iki ekranda da aynı `Filtre` alt penceresi düzenini uygula.
   - Forum yorumlarını kompaktlaştırıp yanıtları Instagram tarzı `Yanıtları gör (N)` / `Yanıtları gizle` ile açılır-kapanır yap; her yorum ve yanıta şikayet butonu ekle.
   - Mezat boş durumundaki ikinci ilan ver butonunu kaldır; tüm Meydan aksiyon butonlarını `CompactActionFab` bileşeninde birleştir ve tüm yeni ilan/konu/mekan açma ekranlarına `TrustScoreWarningBanner` ekle.
   - `supabase/seed_realistic_mezat.sql` ile troll Mezat ilanlarını temizleyip gerçekçi yurt ilanları yükle.

3. **Yurt Konumları & Mekanlar & Admin Şikayet:**
   - `DormLocationsScreen` içine `Tümü / Kız / Erkek` filtresi ekle.
   - `PlacesScreen` içine arama çubuğu ve öneren adını gizli tutarak doğrudan `Şikayet Et` aksiyonu ekle (`Place.createdBy` Admin paneline çözümlensin).
   - `reportDialog` içine asılsız şikayetlerin güven skorunu düşüreceğine dair bilgilendirme ekle; `AdminShell` Gelen Talepler sekmesine `Şikayet` bölümü ekleyerek Şikayet Eden ve Şikayet Edilen kullanıcıları çift taraflı güven skoru yaptırımıyla göster.

4. **Sohbetlerim & Canlı Okunmamış Bildirimi:**
   - `ChatScreen` üstündeki çift başlığı kaldırıp geri butonlu tek desenli `AuraHeader` uygula.
   - Meydan sağ üst sohbet ikonuna canlı okunmamış mesaj sayı rozeti (`Badge`), `ConversationsScreen` listesine ise `Okundu / Okunmadı` ayrımı ve `chatReadMapProvider` takibi ekle.
```

## Kabul Kriterleri
- `0021_gender_dorm_visibility.sql` (`d.dorm_type` ile) hatasız çalışır.
- Forum, Mezat, Mekan ve Sohbetlerim akışları tüm testlerden (`flutter test`) geçer.
