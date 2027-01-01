# PDD Ekran Promptu — `ForumScreen` (Toplu Forum ve Alt Yanıt Sistemi)

## Amaç
Öğrencilerin yurt veya Malatya genelinde soru sorabildiği, tartışabildiği, kompakt yorum/yanıt yapısına sahip güvenli bir forum ekranı sunmak.

## Ekran ve Kart Tasarımı
- **Filtreler:** `Tüm Yurtlar`, `Erkek Yurtları` / `Kız Yurtları` (cinsiyet ikonlu, sayı etiketi olmadan şık kapsül butonlar), `Sadece Yurdum` ve kategori filtreleri.
- **Kompakt Forum Kartı ve Detay Ekranı:**
  - Başlık, içerik, kategori, kalan yayın süresi (`maks. 3 gün`), anonim veya profil adı.
  - **Yorum ve Yanıt Tasarımı (Instagram Mantığı):**
    - Yorum kartları kompakt ve aurası bozulmadan az yer kaplayacak şekilde tasarlanır.
    - Alt yorumlar varsayılan olarak gizlidir; `Cevapla` butonunun hemen sağında yer alan `Yanıtları gör (N)` butonuna basıldığında alt yanıtlar açılır.
- **Yeni Forum Başlığı Açma:**
  - Kullanıcı dostu konumlandırılmış buton; ekran içinde çift buton bulunmaz.
  - Alt kısımda kırmızı uyarı kutusu: *"Güven skorunu korumaya dikkat et! Kurallara aykırı paylaşımlar puanını düşürür ve paylaşım yetkini kısıtlar."*
- **Şikayet ve Güven Skoru:**
  - Hem ana forum gönderileri hem de tekil yorum/yanıtlar şikayet edilebilir.
  - Şikayet penceresinde asılsız şikayetlerin güven skorunu düşüreceği bilgisi ve SS yükleme önerisi yer alır.
  - `trust_score <= 50` kullanıcılar konu açamaz, yorum/yanıt yazamaz.

## İlgili Referanslar
- `Modules/Forum/base.md`
- `Modules/Forum/authz.md`
- `Rules/ModerationAndUgcRules.md`
