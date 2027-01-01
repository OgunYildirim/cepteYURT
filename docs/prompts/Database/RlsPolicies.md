# PDD Veritabanı Promptu — `RlsPolicies.md` (RBAC, Yurt İzolasyonu ve Güven Skoru RLS)

## Amaç
Veritabanındaki tüm tablolarda Row Level Security (RLS) politikalarını aktif tutarak yalnızca `student` ve `admin` rollerinin yetkisi dahilindeki satırlara erişmesini sağlamak.

## PDD Promptu
```text
Tüm Supabase tablolarında RLS'i etkinleştir ve aşağıdaki güvenlik kurallarını uygula:

1. **Yardımcı Güvenlik Fonksiyonları (`SECURITY DEFINER`):**
   - `is_admin()`: Mevcut `auth.uid()` kullanıcısının `profiles.role = 'admin'` olup olmadığını döner.
   - `can_write_ugc()`: Kullanıcının `trust_score > 50` olduğunu doğrular (`<= 50` ise Okuyucu Modu).
   - `my_dorm_id()` ve `my_dorm_gender()`: Öğrencinin kayıtlı yurdunu ve cinsiyet tipini döner.

2. **Rol İzolasyonu (`Student` vs `Admin`):**
   - `profiles.role` ve `profiles.trust_score` sütunları doğrudan istemci `UPDATE` sorgularıyla değiştirilemez; yalnızca `is_admin()` veya güvenli RPC üzerinden güncellenir.
   - `reports` (şikayetler) tablosunda öğrenci yalnızca kendi gönderdiği şikayetleri görebilir; tüm şikayetleri listeleme ve sonuçlandırma yetkisi yalnızca `is_admin()`'dedir.
   - Admin hesapları `blocked_users` tablosuna eklenemez (veritabanı kontrolü ile korunur).

3. **Yurt ve Cinsiyet Kapsamı İzolasyonu:**
   - `laundry_machines` ve `laundry_sessions`: Öğrenci yalnızca `dormitory_id = my_dorm_id()` olan satırları okuyup işlem yapabilir.
   - `forum_posts` ve `mezat_listings`: `my_dorm` kapsamlı kayıtlar yalnızca aynı yurttaki öğrencilere; `male_dorms`/`female_dorms` kapsamlı kayıtlar yalnızca ilgili cinsiyet tipindeki yurtların öğrencilerine görünür (`is_admin()` tümünü görebilir).

4. **Okuyucu Modu (`trust_score <= 50`) Yazma Engeli:**
   - `forum_posts`, `forum_comments`, `meal_reviews`, `mezat_listings`, `places`, `efootball_participants` tablolarındaki `INSERT` politikaları `can_write_ugc()` şartını zorunlu kılar.
```

## İlgili Referanslar
- `Security/Authorization.md`
- `Rules/TrustScoreRules.md`
- `Rules/ModerationAndUgcRules.md`
