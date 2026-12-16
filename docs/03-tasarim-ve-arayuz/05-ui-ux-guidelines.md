# 05 — UI / UX Tasarım Rehberi (`cepteYURT`)

## 1. Rol Bazlı Görsel Ayrım (Visual Separation)

Üç kullanıcı rolünün yanlışlıkla karışmaması ve kurumsal güven hissinin güçlenmesi için her panel kendi başlık rengine ve ikon diline sahiptir:

| Panel / Bölge | Ana Renk (Hex) | Vurgu Rengi | Alt Menü / Sekme Yapısı |
| --- | --- | --- | --- |
| **Öğrenci — Resmi İşlemler** | Koyu Çam / Teal `#0F766E` | Kayısı Kehribarı `#F59E0B` | `StudentShell` — 4 sekme (Ana Sayfa, Hizmetler, Meydan, Profil) |
| **Öğrenci — Öğrenci Meydanı** | Mor / Topluluk `#7C3AED` | Başarı Yeşili `#16A34A` | `Meydan` sekmesi + `"Memura Kapalı"` kilit rozeti |
| **Yurt Memuru Paneli** | Koyu Lacivert-Slate `#1E3A5F` | Beyaz / Kehribar | `StaffShell` — 3 sekme (Talepler, Duyuru & Tesis, Yemek & Kantin) |
| **Sistem Yöneticisi Paneli** | Koyu Antrasit `#1C1917` | Kayısı Kehribarı `#F59E0B` | `AdminShell` — 4 sekme (Genel Bakış, Yurtlar, Yetki & Rol, Moderasyon) |

### Durum Renkleri
- `iletildi` / Pasif: `Colors.blueGrey`
- `inceleniyor` / Dolu Makine / Bekleyen: Kayısı `#F59E0B`
- `isleme_alindi`: `Colors.blue`
- `cozuldu` / Boş Makine / Ücretsiz: Başarı Yeşili `#16A34A`
- Acil / Arızalı Makine / Hata: Tehlike Kırmızısı `#DC2626`

---

## 2. Tema & Bileşen Standartları (`lib/core/core.dart`)

- **Tasarım Sistemi:** Material 3 (`useMaterial3: true`), `ColorScheme.fromSeed`.
- **Açık / Koyu Tema:** `buildTheme(brightness: Brightness.light | dark)` — Açık arka plan `#F6F8F8` / kart `#FFFFFF`; Koyu arka plan `#0F172A` / kart `#1E293B`.
- **Kartlar:** `elevation: 0`, `borderRadius: 16`, ince `%6–7` kenar çizgisi (`BorderSide`).
- **Girdi Alanları:** `filled: true`, `borderRadius: 12`, anlaşılır `labelText` ve `prefixIcon`.
- **Ana Aksiyon Butonları:** `FilledButton`, `minimumSize: Size.fromHeight(48)`, `borderRadius: 12`.
- **Rozetler (`Pill`):** Yatay `8px`, dikey `3px` iç boşluk, `%12` opaklıklı zemin, `maxLines: 1`, `TextOverflow.ellipsis` (dar ekranlarda taşma korumalı!).

---

## 3. Zorunlu Ekran Durumları (UX Kalite Kapısı)

1. **Loading State:** `AsyncView` üzerinden ortalanmış `CircularProgressIndicator`.
2. **Error State:** Kırmızı `Icons.error_outline`, Türkçe hata mesajı (`errorMessage()`) ve `Tekrar dene` butonu.
3. **Empty State:** `EmptyState` bileşeni ile `56px` soluk ikon, açıklayıcı Türkçe metin ve gerekirse birincil aksiyon butonu (örn. *"İlan Aç"*).
4. **Refresh:** Liste ekranlarında `RefreshIndicator` ile aşağı çekerek yenileme.
5. **Doğrulama & Bildirim:** Kısa uyarı ve başarı mesajları `toast()` (`SnackBarBehavior.floating`) ile; kritik kararlar `confirm()` `AlertDialog` ile.

---

## 4. Responsive ve Taşma (Overflow) Kuralları

- Tüm `Row` içindeki değişken uzunluklu `Text` veya `Pill` bileşenleri `Expanded` veya `Flexible` ile sarılmalıdır.
- Ana sayfa kart kaydırıcıları ve yatay filtre şeritleri (`ChipBar`) sabit yükseklikte yatay `ListView` kullanmalıdır.
- Form ekranları `SingleChildScrollView` / `ListView` içinde `ConstrainedBox(maxWidth: 420)` (giriş ekranları) ile web ve tablette orantılı görünmelidir.
- Alt gezinme çubuğu (`NavigationBar`) 4 sekmeden (memurda 3 sekme) fazla öğe barındırmamalıdır.
