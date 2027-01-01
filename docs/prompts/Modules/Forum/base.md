# Modules / Forum / base.md

## Modül Amacı
3 gün süreli, anonim veya açık kimlikli, 3 seviyeli yurt kapsamlı (`Tümü`, `Kız/Erkek Yurtları`, `Yurdum`), Instagram tarzı yanıt aç/kapat özellikli Öğrenci Toplu Forumu.

## PDD Temel Promptu
```text
`ForumScreen`, `ForumFormScreen` ve `ForumDetailScreen` modülünü oluştur:
1. **3 Seviyeli Yurt Kapsamı (`0021`):** Konu açarken "Kimler Görebilsin?" (`Tümü`, `Kız Yurtları`/`Erkek Yurtları`, `Yurdum`) seçilir; `ForumScreen` üstünde arama çubuğu + aktif filtre rozetli `Filtre` alt penceresi (`Yurt Kapsamı`, `Sıralama`, `Kategori`) bulunur.
2. **Süre & Anonimlik:** Konu en fazla 3 gün yayında kalır; hem konu açarken hem yorum/cevap yazarken kalıcı Anonim seçeneği bulunur.
3. **Instagram Tarzı Kompakt Yorum & Yanıtlar:**
   - `_ForumCommentCard` kompakt padding ve `AuraCard` tasarımıyla çizilir.
   - Alt yanıtlar varsayılan olarak gizlidir; `Cevapla` butonunun hemen sağında kart içinde `Yanıtları gör (N)` / `Yanıtları gizle` butonu yer alır ve yeni yanıt gönderildiğinde otomatik açılır.
4. **Uyarılar:** `ForumFormScreen` altında `TrustScoreWarningBanner` ve `CompactActionFab` (`Yeni Form Aç`) kullanılır.
```

## Kapsam Dışı
- Forum gönderileri 3 günden uzun süre kalıcı olarak sabitlenmez (`maks. 3 gün` otomatik süre).
- Alt yorumlar/yanıtlar ana akışta açık ve kaba kartlar halinde yığılmaz; `Yanıtları gör (N)` ile açılır.
- Aynı ekranda çift "Yeni Form / Başlık Aç" butonu gösterilmez.
- `trust_score <= 50` olan kullanıcılar konu açamaz, yorum/yanıt yazamaz.
