# Rules / DormAndGsbRules — Yurtlar, GSB Wi-Fi & Konum Kuralları

## Detaylı PDD Promptu
```text
Malatya KYK ve özel yurtları, GSB ağ doğrulaması ve yurt değişikliği iş kurallarını şu şekilde uygula:

1. **Kapsanan 10 Malatya Yurdu (`0016`, `0017`):**
   - Kız Yurtları (4): Eşref Bitlis Kız, Malatya Kız, Gözde Kız, Sultanlar Sarayı Kız.
   - Erkek Yurtları (6): Beydağı A Blok Erkek, Beydağı B Blok Erkek (`Kaşifler Sokak: 38.340155, 38.419328`), Battalgazi Erkek, İlhan Akıncı Erkek, TÜGVA Erkek, Ayşe Kurel Erkek.
   - Her yurdun gerçek GPS koordinatı, adresi, türü (`kiz` / `erkek`) ve çamaşır makinesi sayısı tanımlıdır.

2. **Kayıt & Profilde Yurt Değişikliği (`0015`):**
   - İlk kayıtta GSB Wi-Fi SSID ve Malatya GPS sınırı (`isInMalatya`) doğrulanır; yurt kullanıcı tarafından `_DormPickerSheet` içinden seçilir.
   - Kayıt sonrası öğrenci profilinden yurdunu tek başına değiştiremez (erkek öğrencinin kız yurdu seçmesini önlemek için); yalnızca **Talep Et** butonuyla gerekçeli yurt değişikliği talebi oluşturabilir.
   - Talep Admin panelindeki `Gelen Talepler -> Yurt` sekmesine düşer; Admin onaylarsa profilin yurdu güncellenir.
```
