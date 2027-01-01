# Security / Authorization Prompt — cepteYURT

## Amaç
2 rollü RBAC (`student`, `admin`), Supabase PostgreSQL RLS politikaları, yurt/cinsiyet kapsamı denetimi ve Güven Skoru (Liyakat Puanı) tabanlı yazma kısıtlamalarının tanımlanması.

## Detaylı PDD Promptu

cepteYURT için yetkilendirme (Authorization) ve veri erişim katmanını aşağıdaki kurallarla oluştur:

1. **2 Rollü RBAC (`UserRole.student`, `UserRole.admin`):**
   - Sistemde yalnızca `student` ve `admin` rolleri bulunur.
   - `AuthGate`, `Profile.role` değerine göre öğrenciyi `StudentShell`'e, yöneticiyi `AdminShell`'e izole şekilde yönlendirir.
   - Veritabanında `public.is_admin()` ve `public.is_active_student()` yardımcı fonksiyonları tüm RLS politikalarının temelini oluşturur.

2. **3 Seviyeli Yurt & Cinsiyet Kapsamı (`0021_gender_dorm_visibility.sql`):**
   - `forum_topics` ve `mezat_items` kayıtları `visibility` (`all`, `female_dorms`, `male_dorms`, `dorm`) alanına sahiptir.
   - `can_view_dorm_scope(visibility, dormitory_id, user_id)` RLS fonksiyonu ile:
     - `all`: Tüm aktif öğrenciler görür.
     - `female_dorms` / `male_dorms`: Yalnızca aynı yurt türüne (`dormitories.dorm_type`) kayıtlı öğrenciler görür; karşı cins göremez.
     - `dorm`: Yalnızca aynı yurttaki (`profiles.dormitory_id`) öğrenciler görür.
     - Admin tüm içerikleri moderasyon amacıyla görür.

3. **Güven Skoru (Liyakat Puanı) Yetki Kısıtı (`<= 50` Okuyucu Modu):**
   - Her öğrenci 100 puanla başlar (`profiles.trust_score`).
   - Puan `<= 50` seviyesine düşen öğrenciler yalnızca **Okuyucu Modu**nda kalır: yeni form/ilan/yorum/mesaj/mekan/turnuva kaydı oluşturamaz (`guardTrustAction` + backend/RLS doğrulaması).

4. **Gizlilik, Engelleme & Hesap Silme:**
   - Kargo teslim alma kodları yalnızca ilan sahibi ve kargoyu alan kişiye gösterilir.
   - `user_blocks` tablosu ile engellenen kullanıcıların mesajları, ilanları ve yorumları gizlenir; Admin engellenemez.
   - `delete_my_account()` RPC'si öğrencinin profil ve içeriklerini uygulama içinden kalıcı olarak siler.
```
