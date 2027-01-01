# PDD Ekran Promptu — `LaundryScreen` (Çamaşırhane Makine Takibi)

## Amaç
Öğrencinin yalnızca kendi kayıtlı olduğu yurttaki çamaşır ve kurutma makinelerinin anlık doluluk/boşluk durumunu görmesini ve sıra/hatırlatma takibi yapmasını sağlamak.

## Ekran Bileşenleri
- **Yurt Başlığı ve Özet:** Kullanıcının profilindeki yurt bilgisi otomatik gösterilir; başka yurtların makineleri listelenmez.
- **Makine Kartları (Grid / Liste):**
  - Makine numarası, tipi (`Yıkama` / `Kurutma`), durumu (`Müsait`, `Çalışıyor`, `Arızalı`).
  - Çalışan makineler için kalan süre sayacı.
- **İşlem Akışı:**
  - Öğrenci müsait makineyi "Kullanıyorum" olarak işaretleyebilir veya kendi aktif süresini bitirebilir.
  - Makine arızası bildirimi admin/yurt talebi akışına düşebilir.

## İlgili Referanslar
- `Modules/Laundry/base.md`
- `Modules/Laundry/authz.md`
- `Rules/DormAndGsbRules.md`
