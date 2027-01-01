# PDD Ekran Promptu — `ProfileScreen` (Dijital Öğrenci Kartı ve Hesap)

## Amaç
Öğrencinin dijital kimlik kartını, yurt/üniversite doğrulamasını, güven skoru durumunu ve aktif ilan/eşleşme özetlerini tek ekranda sunmak.

## Ekran Bileşenleri
- **Dijital Öğrenci Kartı:**
  - Ad Soyad, avatar baş harfi, `Malatya GSB` rozeti, kayıtlı yurt adı.
  - Kartın üzerinde gereksiz "Talep Et" butonu bulunmaz (talepler yalnızca Profil Düzenle / Hizmetler üzerinden yönetilir).
- **Doğrulama ve Profil Düzenleme:**
  - `.edu.tr` Üniversite E-postası doğrulama penceresi (isteğe bağlı, kod gönderme ile doğrulanmış öğrenci rozeti).
  - Profil düzenleme ekranında konum doğrulama adımı yer almaz; yurt değişikliği talebi aktif olarak hem öğrenci hem admin tarafında çalışır.
- **Güven Skoru ve Aktiviteler:**
  - Mevcut güven skoru (`0-100`) ve eğer `<= 50` ise kısıtlama nedeni.
  - `Aktif Becayiş İlanım`, `Eşleşme Talepleri`, aktif Mezat/Forum gönderileri.

## İlgili Referanslar
- `Modules/Student/base.md`
- `Modules/Student/authz.md`
- `Rules/TrustScoreRules.md`
