# Modules / Student / base.md

## Modül Amacı
Öğrenci ana kabuğu (`StudentShell`), Ana Sayfa (`HomeScreen`), Hizmetler (`ServicesScreen`), Öğrenci Meydanı (`SquareScreen`), Profil (`ProfileScreen`) ve Sol Menü (`StudentDrawer`) akışlarını tanımlar.

## PDD Temel Promptu
```text
Öğrenci ana deneyimini (`StudentShell` — 4 alt sekme + orta yıldırım hızlı araçlar butonu) aşağıdaki yapıyla oluştur:
1. **Ana Sayfa (`HomeScreen`):** Kişiselleştirilmiş selamlama, aktif duyuru bandı, 2x2 Hızlı Araçlar (`_QuickToolsGrid` — kullanıcının son kullandığı modüller, Sabitlenen Kısayollar yok) ve canlı durum özetleri.
2. **Hizmetler (`ServicesScreen`):** `Resmi` (`Yurt Konum`, `Yemek Menüsü`, `Ulaşım Saatleri`, `Kantin`, `Nöbetçi Eczane`, `GSB Wi-Fi`, `İletişim`) ve `Öğrenci Meydanı` (`Toplu Forum`, `Mezat`, `Becayiş`, `Yol Arkadaşı`, `Ortak Sipariş`, `Ödünç & Acil`, `Kargo`, `Çamaşırhane`, `Oyun & Spor`, `Mekan`, `Yarışmalar`) modüllerini arama ve sürükle-bırak sıralama ile sunar (sabitleme/pin butonu ve Kişisel Araçlar yoktur).
3. **Meydan (`SquareScreen`):** 9 sekmeli öğrenci topluluk alanı; sağ üstte canlı okunmamış sohbet rozetli `Sohbetlerim` ikonu bulunur.
4. **Profil (`ProfileScreen`) & Sol Menü (`StudentDrawer`):** Dijital öğrenci kartı (yurt adı sabit + yanında `Talep Et`), isteğe bağlı `.edu.tr` doğrulaması, Güven Skoru (`0–100`) bilgi penceresi, `Görünüm & Ayarlar` (açık/koyu mod, tema rengi, yazı boyutu, köşe stili, dil), `Engellenen Kullanıcılar` ve güvenli çıkış / hesap silme.
```

## Kapsam Dışı
- Ana sayfada izin sayacı, kişisel notlar widget'ı ve sabitlenen kısayollar yer almaz.
- Dijital Öğrenci Kartı üzerinde "Talep Et" butonu bulunmaz (yurt değişiklik talebi Profil Düzenle üzerinden yapılır).
- Profil düzenleme ekranında konum doğrulama adımı yer almaz.
- Uygulamada ayrı bir ara yönetim/memur rolü bulunmaz.
