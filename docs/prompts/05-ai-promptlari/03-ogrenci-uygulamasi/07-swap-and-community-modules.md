# Prompt 07 — Becayiş (Otomatik Çapraz Eşleşme) ve Topluluk İlanları

- **Sıra:** 7 / 13
- **Bağımlılık:** `04-student-shell-home-services.md`, `08-chat-and-notifications.md`
- **Hedef Dosyalar:** `lib/features/modules/shared.dart`, `lib/features/modules/swap_screens.dart`, `lib/features/modules/posts_screens.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **Öğrenci Meydanı**’nın ana modüllerini oluştur: ortak bileşenler (`shared.dart`), **Becayiş** (`swap_screens.dart`) ve 7 ilan türünü tek yapıdan yöneten **Topluluk İlanları** (`posts_screens.dart`).

### 1. `shared.dart` — Ortak Topluluk Bileşenleri
- `PersonRow(profile, dense)`: baş harf avatarı, ad, `VerifiedBadge`, bölüm • sınıf alt başlığı.
- `dormName(map, id)` yardımcısı.
- `openChatByRef(context, ref, kind, refId)` ve `openChat(context, conversationId)`.
- `reportDialog(context, ref, targetType, targetId)`: gerekçe metni alıp `reports` tablosuna şikayet ekler.

### 2. Becayiş Modülü (`swap_screens.dart`)
- **Ekranlar:** `SwapScreen(embedded)`, `SwapDetailScreen`, `SwapFormScreen`, `MySwapScreen`, `SwapRequestsScreen` (`Gelen` / `Giden` sekmeleri).
- **İş Kuralları:**
  - Kullanıcının yurt tipi (`kiz` / `erkek`) ile uyumsuz ilanlar listelenmez ve hedef yurt seçiminde gösterilmez.
  - Üstte `Mevcut yurt`, `Gitmek istediği yurt`, `Oda tipi` popup filtreleri bulunur.
  - Kullanıcı başına en fazla **1 aktif ilan** açılabilir (`"Zaten aktif bir becayiş ilanın var. Yenisini açmak için önce arşivle."`).
  - İlan kartında yön göstergesi (`[Mevcut Yurt] → [Hedef Yurt(lar)]`), oda tipi, `ACİL` etiketi, karşı taraf benim yurduma gelmek istiyorsa `"Sana uygun"` rozeti ve `PersonRow` gösterilir.
  - `MySwapCard`, `swapMatches` sonucunu okuyup `"Birebir becayiş eşleşmesi bulundu! (N)"` uyarısı verir.
  - `SwapRequestsScreen` içinde gelen taleplerde `Onayla` / `Reddet`, onaylanmış taleplerde `Sohbet` ve `Eşleşme Tamamlandı` (`complete_swap` → her iki ilanı `matched` yapar) butonları yer alır.
  - Her detay ekranında sağ üstte `reportDialog(..., 'swap_listing', l.id)` ikonu bulunur.

### 3. Çok Türlü Topluluk İlanları (`posts_screens.dart`)
`PostConfig` sözlüğü ile **7 `PostKind`** türünü tek ekran ailesinde (`PostsScreen`, `PostCard`, `PostDetailScreen`, `PostFormScreen`, `MyPostsScreen`) parametrik olarak yönet:
1. **`secondHand` (İkinci El & Eşya Devri):** `approval: true`, `photos: true` (≤3), `hasPrice: true` (`Ücretsiz devir`), kategoriler: `Mini Buzdolabı, Kettle / Elektronik, Masa Lambası, Ders Kitabı, Mobilya, Diğer`.
2. **`ride` (Yol Arkadaşı):** `capacityLabel`, `startLabel`, ekstra `fare` (tahmini taksi ücreti ₺); doğrudan katılım + grup sohbeti.
3. **`groupOrder` (Ortak Sipariş):** Aynı yurtla sınırlı, `capacityLabel`, `startLabel`, ekstra `min_cart`; doğrudan katılım + grup sohbeti.
4. **`borrow` (Ödünç & Acil İhtiyaç):** Aynı yurtla sınırlı, `approval: true`, 24 saat sonra otomatik kapanır; ekstralar: `return_time`, `urgency`.
5. **`cargo` (Kargo Yardımlaşma):** Aynı yurtla sınırlı, `approval: true`; ekstralar: `window`, `size` (`Küçük/Orta/Ağır`), `point`.
   - **Kritik Güvenlik Kuralı:** `delivery_code` alanı formda opsiyonel olarak alınır ancak **ilan detayında diğer öğrencilere ASLA gösterilmez**; yalnızca ilan sahibi talebi onayladığında `respondPost(..., cargoDeliveryCode: code)` üzerinden özel sohbete otomatik gönderilir.
6. **`game` (Oyun & Spor — 4. Aranıyor):** `capacityLabel`, `startLabel`, ekstra `location`; kontenjan dolunca/saat geçince kapanır.
7. **`skill` (Yurt İçi Yetenek & Destek):** `approval: true`, `hasPrice: true` (`Ücretsiz` veya sembolik ücret), ekstra `type` (`Yardım edebilirim / Yardım arıyorum`).

- `PostsScreen` içinde arama çubuğu ve kategori `ChipBar` bulunur.
- `PostDetailScreen` ilan sahibi için `_OwnerPanel` (gelen talepler, Onayla/Reddet, Sohbeti Aç, Kapat, Sil), diğer öğrenciler için `_JoinPanel` (Katıl / Talep Gönder / Sohbeti Aç) gösterir.

### 4. Öğrenciler Arası Toplu Forum (`forum_screens.dart`)
- **Görünürlük:** Yalnızca `UserRole.student` görebilir (admin panelinde yoktur; RLS admina `0` satır döner). `SquareScreen` ilk sekmesi (`Toplu Forum`), `HomeScreen` kompakt kartı ve `Hizmetler` kataloğunda yer alır.
- **Form Açma:** Kategori (`Genel`, `Tavsiye`, `Ders & Sınav`, `Yurt Yaşamı`, `Etkinlik`), başlık (3–120), açıklama (5–1500) ve süre (`1 / 2 / 3 gün`) seçilir. Maksimum yayın süresi **3 gündür**.
- **Yorum & Cevap:** Diğer öğrenciler forma öneri/tavsiye/yorum yazabilir; her yorumun altındaki **`Cevapla`** butonuyla o yoruma doğrudan yanıt (`parent_comment_id`) verilebilir.
- **Silme & Süre Dolumu:** Yazar kendi formunu ve yorumunu onay diyaloğuyla silebilir; süresi dolan formlar otomatik gizlenir ve `cleanup_expired()` tarafından silinir.
- *Geliştiricinin Verdiği Ham Prompt (Prompt 24 bölümü):* `"yine sadece öğrencilerin görebileceği öğrencilerin kendileri arasında konuşabileceği bir form widgetı buraa öğrenciler bir form açabilir diğer kullanıcılar o forma öneri tavsiye yorum yazabilir veya bir kullanıcı yazılmış diğer formlara cevap yazabilir ve formlar maxsimum 3 gün kalabilir şekilde ayarlanmalı kullanıcı isterse silebilir"`

### 5. Mezat — Satılık & Kiralık Kart Widget ve Modülü (`mezat_screens.dart`)
- **Görünürlük:** Yalnızca öğrencilere açıktır (admin dışındaki yetkisiz rollere kapalıdır). `HomeScreen` üzerinde **`MezatCardWidget`**, `SquareScreen` içinde **`Mezat`** sekmesi ve `Hizmetler` kataloğunda yer alır.
- **İlan Türleri:** `Satılık` veya `Kiralık` (`Günlük`, `Haftalık`, `Aylık` periyot seçimiyle). Kategori, başlık, açıklama, fiyat (`₺`), opsiyonel fotoğraf (≤3).
- **Zorunlu Telefon + Gizlilik:** İlan açarken geçerli telefon numarası (`≥10` rakam) **zorunludur**; ancak telefon numarası diğer öğrencilere **gösterilmez**, ayrı `mezat_contacts` özel tablosunda saklanır (yalnızca sahibi/admin okur).
- **Mesajlaşma:** İlan detayında **`Satıcıya Mesaj Gönder`** butonu `start_mezat_chat` RPC’si ile uygulama içi sohbet (`ChatScreen`) açar.
- *Geliştiricinin Verdiği Ham Prompt (Prompt 25 bölümü):* `"Mezat diye bir card widget da yapalım eğer böyle bir şey yapmadıysak kullanıcılar kullanmadıkları eşyaları satıp kiralıyabilmeli kullanıcı ordaki ürünleri görebilmeli ve mesajlaşma yolu ile iletişme geçebilmeli ilanı açarken telno yazma gibi bi zorunluluğu olmalı"`
````
