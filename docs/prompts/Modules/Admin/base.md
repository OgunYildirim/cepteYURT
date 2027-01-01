# Modules / Admin / base.md

## Modül Amacı
Sistem Yöneticisi (Admin) paneli (`AdminShell`) üzerinden genel istatistik, 10 yurt yönetimi, içerik/bildirim/duyuru, kullanıcı/güven skoru ve gelen taleplerin (yurt değişikliği, içerik şikayetleri, iletişim) yönetilmesi.

## PDD Temel Promptu
```text
5 sekmeli `AdminShell` yönetim panelini oluştur:
1. **Genel Bakış:** Yurt, öğrenci, aktif ilan, açık arıza/şikayet ve bekleyen talep özet metrikleri.
2. **Yurtlar:** 10 Malatya yurdu (`kiz` / `erkek`), adres, GPS koordinatı, çamaşır makinesi sayısı ve yurt ekleme/düzenleme.
3. **İçerik (`AdminContentTab`):** Duyuru yayınlama (`📣 Yönetim Duyurusu`), Bildirim Merkezi & Gönderilenler geçmişi, eFootball Turnuva Yönetimi (5 sekmeli `AdminEfootballScreen`), Çamaşır & Kurutma makine durumu, Yemek Menüsü yönetimi, Kantin & Mekanlar (eski `Yarışma Odası & Kazananlar` kartı kaldırılmıştır).
4. **Kullanıcılar:** Öğrenci/Admin arama, rol/yurt düzenleme, engelleme ve `showAdminTrustScoreSheet` ile dinamik Güven Skoru (Liyakat Puanı) düşürme/artırma/geri alma.
5. **Gelen Talepler (`_AdminModerationTab`):** 3 alt bölüm:
   - `Yurt`: Öğrenci yurt değişikliği taleplerini onaylama/reddetme (`0015`).
   - `Şikayet`: Forum, Mezat, Mekan, Sohbet ve tüm içerik şikayetlerinde hem **Şikayet Eden** hem **Şikayet Edilen** kullanıcıyı, SS kanıtını ve `İçeriği Kaldır / Şikayeti Kapat / Puan: Şikayet Edilen / Puan: Asılsız Şikayetçi` aksiyonlarını gösterme.
   - `İletişim`: İletişim & destek taleplerini yanıtlama/çözme.
```

## Kapsam Dışı
- Ayrı bir ara yönetim/memur paneli veya üçüncü kullanıcı rolü bulunmaz; tüm yönetim tek `AdminShell` altındadır.
- Admin panelinde eski "Yarışma Odası" ve sabit kazananlar widget'ı yer almaz; bunun yerine eFootball Turnuvası altında "Önceki Turnuva Kazananları" arşivi bulunur.
- Admin, eFootball maç saatlerini manuel sıfırlama/tekrar oynatma gibi gereksiz müdahalelerle kurguyu bozmaz; yalnızca itiraz/kazanan ve güven skoru cezalarını yönetir.
