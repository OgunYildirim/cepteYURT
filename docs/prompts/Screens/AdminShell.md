# PDD Ekran Promptu — `AdminShell` (Yönetim ve Moderasyon Paneli)

## Amaç
`cepteYURT` yöneticisinin yalnızca `admin` rolüyle erişebildiği; şikayet, güven skoru, eFootball turnuvası, yurt/ilan ve duyuru yönetimini tek merkezden yürüttüğü ekranı tanımlamak.

## Tasarım ve Tema
- Öğrenci arayüzüyle uyumlu `cepteYURT` Aura koyu/açık tema paleti kullanılır.
- Uygulamada ayrı bir "Yönetim" ara rolü yoktur; yalnızca `admin` ve `student` rolleri vardır.

## Panel Sekmeleri ve Yetenekleri
1. **Şikayet & Güven Skoru Merkezi:**
   - Forum gönderileri, forum yanıtları, Mezat ilanları, Mekan önerileri, Sohbetler, Engellenen Kullanıcı şikayetleri ve eFootball maç itirazları canlı olarak buraya düşer.
   - Her şikayette: şikayet eden, şikayet edilen, hedef içerik, açıklama ve yüklenen ekran görüntüsü (SS) görüntülenir.
   - Admin esnek karar mekanizması: Şikayeti onayla ve suçlunun puanını esnek miktarda düşür VEYA asılsız şikayet ise şikayetçinin puanını düşür VEYA hatalı kararı geri al.
2. **eFootball Turnuva Kontrol Merkezi:**
   - Katılımcıları görüntüleme, sahte/troll `gamerTag` çıkaranı turnuva başlamadan çıkarma ve güven skoru cezası verme.
   - Kontenjan dolmadan "Mevcut Katılımcılarla 1. Turu Başlat" (tarih otomatik `D+1` atanır).
   - İtirazlı maçlarda zorunlu SS'leri inceleyip kazananı seçme + haksız tarafa/asılsız itirazcıya esnek güven skoru cezası verme.
   - Tüm maç ve itirazlar bitince "Sonraki Turu Başlat" (itiraz varken kilitli kalır; `00:00` sonrası aynı gün olarak atanır).
   - Turnuva bitiminde şampiyonu "Önceki Turnuva Kazananları" arşivine otomatik işleme.
3. **Duyurular, Yurt Talepleri, Yemek Menüsü ve Nöbetçi Eczane Yönetimi:**
   - Toplu/yurt bazlı duyuru yayınlama, talep durumlarını güncelleme, menü ve nöbetçi eczane akışını denetleme.

## İlgili Referanslar
- `Modules/Admin/base.md`
- `Modules/Admin/authz.md`
- `Rules/TrustScoreRules.md`
