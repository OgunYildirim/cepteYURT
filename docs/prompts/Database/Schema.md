# PDD Veritabanı Promptu — `Schema.md` (Tablolar, ENUM'lar, İlişkiler ve İndeksler)

## Amaç
`cepteYURT` platformunun PostgreSQL (Supabase) veritabanı şemasını iki izole rol (`student`, `admin`), yurt bazlı izolasyon, güven skoru ve yüksek eşzamanlılık gereksinimlerine göre hatasız biçimde tasarlamak.

## PDD Promptu
```text
Supabase PostgreSQL üzerinde `cepteYURT` için aşağıdaki veri modelini oluştur:

1. **Temel ENUM ve Türler:**
   - Kullanıcı rolleri: yalnızca `student` ve `admin`.
   - Yurt cinsiyeti: `erkek` / `kiz` (metin veya enum tutarlılığı; `dormitories` tablosunda cinsiyet sütunu açıkça tanımlanır).
   - Talep/Şikayet durumları: `pending`, `approved`, `rejected`, `resolved`, `dismissed`.
   - Turnuva & maç durumları: `registration_open`, `in_progress`, `completed`, `pending_time`, `room_ready`, `voting`, `disputed`.

2. **Çekirdek Tablolar:**
   - `dormitories`: Malatya'daki 11 yurt (ad, cinsiyet tipi, koordinatlar, çamaşır makinesi sayısı).
   - `profiles`: `auth.users` ile 1-1 ilişkili; `full_name`, `role` (`student`/`admin`), `dormitory_id`, `trust_score` (varsayılan `100`, `0..100` arası), `trust_restriction_reason`, `edu_verified`, `fcm_token`.
   - `laundry_machines` & `laundry_sessions`: Yurt bazlı makineler, başlatan kullanıcı oturumları ve bitiş zamanları.
   - `meals` & `meal_reviews`: Günlük kahvaltı/akşam menüleri, puanlar ve saat pencereli yorumlar.
   - `forum_posts`, `forum_comments` (alt yanıt için `parent_id` destekli): 3 günlük süre, anonim seçeneği ve kapsam (`all`, `same_gender`, `my_dorm`).
   - `mezat_listings`: İkinci el / kiralık ilanlar, kapsam filtresi (`all`, `male_dorms`, `female_dorms`, `my_dorm`).
   - `places` & `place_ratings`: Öğrenci mekan önerileri, yıldız puanı ve reklam/indirim etiketleri.
   - `conversations`, `messages`, `blocked_users`, `reports`: Sohbetler, okundu bilgisi, engelleme ve SS URL'li şikayet kayıtları.
   - `efootball_tournaments`, `efootball_participants`, `efootball_matches`, `efootball_champions`: Turnuva, tekil `gamer_tag`, tur/maç ağacı ve geçmiş şampiyon arşivi.
   - `dorm_change_requests` & `notifications`: Yurt değişiklik talepleri ve bildirim geçmişi.

3. **İndeksler ve Kısıtlar:**
   - `profiles(dormitory_id)`, `messages(conversation_id, created_at)`, `forum_posts(expires_at)`, `mezat_listings(visibility, status)`, `efootball_participants(tournament_id, gamer_tag)` üzerinde performans/tekillik indeksleri tanımla.
   - Çift hesap veya sahte katılımı önlemek için aynı turnuvada aynı `gamer_tag` için `UNIQUE(tournament_id, lower(gamer_tag))` kısıtı ekle.
```

## İlgili Referanslar
- `Database/RlsPolicies.md`
- `Database/RpcAndConcurrency.md`
- `Security/Authorization.md`
