# PDD Ekran Promptu — `StudentShell` (Öğrenci Ana Kabuğu, Drawer ve Alt Navigasyon)

## Amaç
Öğrencinin tüm uygulama modüllerine tek merkezden, yüksek performanslı ve tutarlı Aura temasıyla erişmesini sağlayan ana navigasyon kabuğunu tanımlamak.

## Navigasyon Mimarisi
- **Alt Navigasyon Çubuğu (4 Sekme + Orta Hızlı Erişim):**
  1. `Ana Sayfa`: Günlük özet, duyurular, yaklaşan yemek/otobüs özeti, güven skoru durumu. (Not: İzin sayacı, notlar widget'ı ve sabitlenen kısayollar kaldırılmıştır.)
  2. `Hizmetler`: Yemekhane, Ulaşım (MOTAŞ), Çamaşırhane, Nöbetçi Eczane, Yurt Talepleri, eFootball Turnuvası, Engellenen Kullanıcılar ve Sohbetler kısayolları.
  3. `Meydan`: Öğrenci Meydanı (`Toplu Forum`, `Mezat`, `Mekan`, `Becayiş (Nakil)`, `Yol Arkadaşı`). Sağ üstte okunmamış mesaj rozetli Sohbetler ikonu bulunur.
  4. `Profil`: Dijital Öğrenci Kartı, profil düzenleme, `.edu.tr` doğrulama, aktif ilanlar ve güven skoru detayları.
- **Sol Çekmece Menüsü (Drawer — 3 Çizgi):**
  - Kullanıcı adı, yurdu, güven skoru özeti (`0-100`).
  - `Engellenen Kullanıcılar` listesi: Engeli kaldır veya ekran görüntüsü + sebep ekleyerek kullanıcıyı şikayet et aksiyonları.
  - Tema seçimi (Açık / Koyu Aura teması), çıkış yap.

## Durum ve Güven Skoru Entegrasyonu
- Kullanıcının `trust_score` değeri `<= 50` ise alt/üst kısımda kısıtlama bilgilendirme bandı veya ilgili ekranlarda salt okunur (read-only) mod uyarısı aktif olur.
- Okunmamış sohbet mesajı sayısı Realtime ile dinlenir ve Meydan sağ üst ikonundaki bildirim rozeti anında güncellenir.

## İlgili Referanslar
- `Modules/Student/base.md`
- `Modules/Student/authz.md`
- `Rules/TrustScoreRules.md`
