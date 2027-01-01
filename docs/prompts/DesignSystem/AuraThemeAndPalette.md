# PDD Tasarım Sistemi Promptu — `AuraThemeAndPalette.md` (Aura Renk Paleti ve Kontrast)

## Amaç
`cepteYURT` uygulamasının hem öğrenci hem admin tarafında tutarlı, yüksek okunabilirlikli ve göz yormayan Aura açık/koyu temasını tanımlamak.

## PDD Promptu
```text
Uygulamanın tema sistemini (`AuraTheme`) aşağıdaki kurallarla oluştur:

1. **Marka Kimliği ve Modlar:**
   - Açık (Light) ve Koyu (Dark) tema desteği; kullanıcı tercihi (`themeMode`, `seedColor`, `uiStyle`, `textScale`, `locale`) `SessionStorage` / yerel depolamada kalıcı tutulur.
   - **Kesin Renk Tokenları (`AppColors`):**
     - `primary`: `#1F5E63` (Derin sakin teal-slate), `primarySoft`: `#2E7277`, `apricot`: `#A0631E` (Malatya kayısısı; koyu temada ikincil `#E0AC6D`), `community`: `#525B84`, `info`: `#3B6B8C`, `danger`: `#A64545`, `success`: `#2E6F56`, `neutral`: `#52606D`.
     - **Açık Tema:** `lightBg`: `#F5F7F8`, `lightSurface`: `#FFFFFF`, `lightBorder`: `#E5EBEF`, `lightInk`: `#1C2730`, `lightMuted`: `#5E6E7A`.
     - **Koyu Tema:** `darkBg`: `#0F151A`, `darkSurface`: `#172027`, `darkBorder`: `#26323C`, `darkInk`: `#E6EDF2`, `darkMuted`: `#97A7B4`.
     - **Seçilebilir Tema Renkleri (`appThemeSwatches`):** `#1F5E63` (Teal-Slate), `#346282` (Arduvaz Mavi), `#4B547D` (Sakin İndigo), `#29664E` (Adaçayı Yeşil), `#A0631E` (Malatya Kayısısı).
   - **Köşe Yuvarlaklığı Stilleri (`AppUiStyle`):** `rounded => 22.0`, `soft => 14.0` (varsayılan), `crisp => 4.0`.
   - Admin paneli de öğrencideki `cepteYURT` Aura temasıyla uyumlu tasarlanır.
   - eFootball turnuva ekranı ise özel neon-lacivert/pembe-mavi yüksek enerjili arena temasına sahiptir.

2. **Yüksek Kontrast ve Okunabilirlik Kuralları:**
   - Koyu ve açık temada hiçbir metin arka planla aynı tonda kalamaz (ör. Yemek Menüsü tarih seçici çubuğundaki tarih yazıları beyaz zemin üstünde beyaz olamaz; temaya uygun yüksek kontrastlı renk kullanılır).
   - Uyarı kutuları: Güven skoru uyarısı koyu kırmızı çerçeveli/yarı saydam arka planlı net uyarı kartı olarak gösterilir.
```

## İlgili Referanslar
- `Screens/MealsScreen.md`
- `Screens/AdminShell.md`
- `Screens/EfootballScreen.md`
