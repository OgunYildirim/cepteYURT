# Modül: Öğrenci Meydanı (`student-square`)

- **Amaç:** Yalnızca doğrulanmış öğrencilerin erişebildiği, yurt memurlarından tamamen izole edilmiş sosyal yardımlaşma, nakil (becayiş) ve şehir keşif alanı sağlamak.
- **İlgili Dosyalar:** `lib/features/square/square_screen.dart`, `lib/features/modules/forum_screens.dart`, `lib/features/modules/swap_screens.dart`, `lib/features/modules/posts_screens.dart`, `lib/features/modules/places_screen.dart`, `lib/features/modules/shared.dart`.
- **Veritabanı Nesneleri:** `forum_topics`, `forum_comments`, `swap_listings`, `swap_matches`, `swap_requests`, `community_posts`, `post_responses`, `places`, `place_votes`, `reports`, `enforce_forum_topic_expiry`, `check_forum_comment_insert`, `sync_forum_reply_count`, `on_swap_listing_created`, `respond_swap_request`, `complete_swap`, `join_post`, `respond_post`, `cleanup_expired`.
- **Alt Alanlar ve İş Kuralları:**
  0. **Öğrenci Toplu Forumu (`forum_screens.dart`):** Yalnızca aktif öğrencilerin görebildiği ve kendi aralarında konuşabildiği form/tartışma alanıdır (`Ana Sayfa` hızlı kartı + `Öğrenci Meydanı` ilk sekmesi + `Hizmetler` kataloğu). Öğrenci kategori (`Genel`, `Tavsiye`, `Ders & Sınav`, `Yurt Yaşamı`, `Etkinlik`), başlık, içerik ve süre (`1 / 2 / 3 gün`) seçerek yeni form açabilir; diğer öğrenciler öneri/tavsiye/yorum yazabilir veya mevcut yorumlara doğrudan **cevap** (`parent_comment_id`) verebilir. Formlar **en fazla 3 gün** aktif kalır (`expires_at <= created_at + 3 gün` SQL + trigger + RLS); süresi dolanlar gizlenir ve `cleanup_expired()` ile silinir. Yazar kendi formunu ve yorumunu istediği zaman silebilir.
  1. **Becayiş:** Kullanıcı başına 1 aktif ilan (`swap_one_active_per_user`). Kız/Erkek yurt tipine göre RLS ile otomatik ayrılır. A→B ve B→A aktif ilanlar otomatik çapraz eşleşir (`swap_matches`) ve bildirim üretir. Telefon paylaşılmaz; onayda sohbet açılır; tamamlanınca her iki ilan `matched` olur.
  2. **İkinci El (`second_hand`):** En fazla 3 fotoğraf, ücretsiz devir veya fiyat; onaylı iletişim.
  3. **Yol Arkadaşı (`ride`):** Kontenjan + kalkış saati; katılımcı grup sohbetine eklenir.
  4. **Ortak Sipariş (`group_order`):** Aynı yurtla sınırlı, kontenjanlı grup siparişi.
  5. **Ödünç & Acil (`borrow`):** Aynı yurtla sınırlı, 24 saat sonra otomatik kapanır.
  6. **Kargo Yardımlaşma (`cargo`):** Aynı yurtla sınırlı; `delivery_code` ilanda **asla görünmez**, yalnızca onaylanan gönüllüye özel sohbetten iletilir.
  7. **Oyun & Spor (`game`):** Eksik kişi sayısı + başlangıç saati; dolunca veya saat geçince kapanır.
  8. **Yetenek & Destek (`skill`):** Ücretsiz veya sembolik ücret etiketi zorunlu.
  9. **Malatya Mekan Önerileri (`places`):** `sessiz_ders`, `uygun_yemek`, `gece_acik`, `sosyal` etiketleri, 1–5 yıldız, ulaşım notu, harita linki ve öğrenci indirimi rozeti.
- **Güvenlik:** Yurt memuru (`staff`) tüm bu tablolardan RLS gereği `0` satır döner. Her ilanda `Şikayet et` ikonu `reports` tablosuna kayıt açar.
