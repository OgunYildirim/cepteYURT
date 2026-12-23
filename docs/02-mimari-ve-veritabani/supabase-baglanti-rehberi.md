# Uzak Supabase Veritabanı Bağlantı Rehberi

Bu rehber, **cepteYURT** uygulamasını yerel bellek içi çalışma modundan (`DemoBackend`) çıkarıp canlı uzak **Supabase (PostgreSQL)** veritabanına ve gerçek e-posta OTP girişine bağlamak için izlenecek kesin adımları içerir.

## 1. Supabase Projesi Oluşturma
1. `https://supabase.com` adresinden ücretsiz bir proje oluşturun (bölge olarak Türkiye’ye yakın **Frankfurt / eu-central-1** önerilir).
2. **Project Settings → API** bölümünden şu iki değeri alın:
   - `Project URL` (`https://<PROJE_REF>.supabase.co`)
   - `anon public` anahtarı

## 2. Veritabanı Şemasını ve Verileri Yükleme
Supabase **SQL Editor** ekranında şu dosyaları sırayla çalıştırın:
1. `supabase/migrations/0001_schema.sql` — 39 tablo, 13 ENUM ve indeksler
2. `supabase/migrations/0002_logic.sql` — `resolve_dorm_from_portal_name`, `handle_new_user` (ad-soyad + GSB yurt kilidi), `protect_profile_columns`, RLS yardımcıları ve RPC’ler
3. `supabase/migrations/0003_rls_storage.sql` — tüm tablolarda Row Level Security (RLS) ve Storage politikaları
4. `supabase/seed.sql` — 7 gerçek Malatya yurdu, bloklar, kantin, ulaşım ve GSB ağ kuralları
5. `supabase/december_2026_meals.sql` — Aralık 2026 yemek menüleri (7 yurt × 31 gün × 2 öğün)

## 3. Gerçek E-posta OTP & Personel Hesapları
- **E-posta OTP:** `Authentication → Providers → Email` altında **Confirm email** açık olmalıdır; üretimde gerçek doğrulama e-postaları için **Authentication → SMTP Settings** alanına Custom SMTP girin.
- **Personel / Yönetici:** İlk yönetici veya memur hesabını `staff_invites` tablosuna ekleyip Authentication üzerinden davet edin; `resolve_staff_email` RPC’si kullanıcı adıyla girişi otomatik çözer.

## 4. Uygulamayı Canlı Supabase Anahtarlarıyla Çalıştırma / Derleme
`supabase/supabase.env.example.json` dosyasını depo kökünde **`supabase.env.json`** adıyla kopyalayıp (`.gitignore` içindedir, GitHub’a gönderilmez) kendi anahtarlarınızı yazın:

```bash
flutter run --dart-define-from-file=supabase.env.json
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=supabase.env.json
```

> **Güvenlik:** Öğrencinin **T.C. Kimlik Numarası** ve **GSB Wi-Fi şifresi** yalnızca cihazda `AndroidKeyStore (AES/GCM)` kasasında tutulur; Supabase’e asla gönderilmez.
