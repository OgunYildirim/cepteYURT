# Prompt 06 — Canlı Çamaşırhane Takibi (1–17) Modülü

- **Sıra:** 6 / 13
- **Bağımlılık:** `04-student-shell-home-services.md`
- **Hedef Dosya:** `lib/features/modules/laundry_screen.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** için `LaundryScreen` canlı çamaşırhane takip ekranını oluştur.

### 1. Amaç ve İş Kuralları
- Yurttaki 1’den N’e kadar (varsayılan 17) numaralandırılmış çamaşır makinelerinin durumlarını `machinesProvider(dormId)` (`supabase_realtime` stream) ile canlı göster.
- `Timer.periodic(const Duration(seconds: 1))` ile dolu makinelerdeki kalan süreyi her saniye güncelle.
- **Durumlar ve Renk Kodları:**
  - `Boş` (`isFree`): Yeşil `#16A34A`
  - `Dolu` (`status == 'dolu' && !isDone`): Kayısı `#F59E0B`, `"Kalan:\nX sa Y dk"`
  - `Bitti` (`isDone`): Yeşil, kendi makinesiyse `"Bitti • Al"`
  - `Arızalı` (`isBroken`): Kırmızı `#DC2626`, `"Arızalı"`

### 2. Arayüz Bileşenleri
1. Eğer öğrencinin aktif bir makinesi varsa (`myMachinesProvider`) en üstte vurgulu **"Aktif Makinen: #N"** kartı + kalan süre + doğrudan **"Boşalt"** butonu.
2. Durum özet şeridi: `Boş (X)`, `Dolu (Y)`, `Arızalı (Z)` ve sağda `"1 Makine Hak"` rozeti.
3. `ChipBar<String>`: `Tümü`, `Boş`, `Dolu`, `Arızalı`.
4. 3 sütunlu `GridView` makine kartları; kullanıcının kendi makinesi kalın teal çerçeve ve `"Benim"` etiketiyle, hatırlatıcı kurulu makineler sağ üstte çan ikonuyla ayrılır.
5. Boş makineye dokunulunca `_DurationSheet` bottom sheet açılır:
   - Hızlı süre çipleri: `30 dk`, `45 dk`, `1 sa`, `1 sa 30 dk`, `2 sa`.
   - Saat (`0–4`) ve Dakika (`0–55`, 5’er artış) seçicileri.
   - `10 dk` altında `Başlat` butonu pasif.
6. Dolu makineye dokunulunca `laundryAlertsProvider` üzerinden **"Bittiğinde Bildir"** hatırlatıcısını aç/kapat ve kullanıcıya toast ile bildir.
7. Arızalı makineye dokunulunca kırmızı toast: `"Bu makine arızalı. Yurt memuru tarafından bakıma alındı."`
8. Kendi makinesine dokunulunca `confirm()` ile boşaltma onayı (`finishLaundry`).

### 3. Güvenlik ve Validasyon
- Tüm kısıtlamalar sunucu tarafında `start_laundry` (`FOR UPDATE` satır kilidi + `laundry_max_per_user`) ve `finish_laundry` (sadece başlatan boşaltabilir) RPC’leri ile zorlanır.
- Makineyi başlatan öğrencinin adı veya kimliği başka öğrencilere **asla** gösterilmez.
````
