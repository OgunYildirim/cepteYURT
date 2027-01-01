# PDD Veritabanı Promptu — `SeedAndCleanData.md` (11 Yurt, Gerçekçi Mezat ve Başlangıç Verileri)

## Amaç
Uygulamanın ilk kurulumunda ve canlı veritabanında Malatya'daki 11 yurdun, gerçekçi Mezat ilanlarının ve örnek yemek/mekan kayıtlarının tutarlı biçimde bulunmasını sağlamak.

## PDD Promptu
```text
Başlangıç ve temizleme (seed) SQL betiklerini aşağıdaki gerçekçi verilerle hazırla:

1. **Malatya Yurt Listesi ve Kesin Koordinatlar (`dormitories` — `0006`, `0014`, `0017`):**
   - `00000000-0000-0000-0000-000000000001`: Bulgurlu Mah. Cuma Sok. No: 12-14 (`38.3455, 38.4162`, Maksan / Bulgurlu Durağı)
   - `00000000-0000-0000-0000-000000000002`: Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7 (`38.3349, 38.4308`, Diş Hekimliği / Rektörlük Durağı)
   - `00000000-0000-0000-0000-000000000003`: Orduzu Mah. Kanyon Cad. Blok No: 17/1 (`38.3506, 38.3686`, Seyrantepe / Beydağı Durağı)
   - `00000000-0000-0000-0000-000000000004`: Üniversite Mah. Elazığ Bulvarı No: 5 (`38.3295, 38.4502`, BESYO / Yonca Kavşak Durağı)
   - `00000000-0000-0000-0000-000000000005`: Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 A Blok (`38.3494, 38.3665`)
   - `00000000-0000-0000-0000-000000000006`: Beydağı B Blok — Üniversite Mah. Kaşifler Sok. (`38.340155, 38.419328`, Üniversite / Kaşifler Sok. Durağı)
   - `00000000-0000-0000-0000-000000000007`: Battalgazi Erkek — Bulgurlu Mah. Elazığ Bulvarı No: 83/5 (`38.3476, 38.4052`, Battalgazi Erkek Yurdu Durağı)
   - `00000000-0000-0000-0000-000000000008`: **TÜGVA Erkek Öğrenci Yurdu** (`erkek`, Orduzu Mah. Yıkılhan Sok. No: 7/A, `38.35157, 38.36439`, `14` makine)
   - `00000000-0000-0000-0000-000000000009`: **Ayşe Kurel Erkek Öğrenci Yurdu** (`erkek`, Üniversite Mah. Karbeyaz Sok. No: 101, `38.3367, 38.4222`, `12` makine)
   - `00000000-0000-0000-0000-000000000010`: **Sultanlar Sarayı Kız Öğrenci Yurdu** (`kiz`, Göztepe Mah. Fevzi Çakmak Cad. No: 1/1, `38.355708, 38.334330`, `14` makine)
   - Her yurt için `dorm_blocks` (`A Blok`, `B Blok`, `C Blok`) ve çamaşırhane makineleri oluşturulur.

2. **Gerçekçi Mezat İlanları:**
   - Test/troll amaçlı anlamsız ilanlar tamamen temizlenir.
   - Öğrenci yaşamına uygun gerçekçi ilanlar eklenir: LED çalışma lambası, elektrikli su ısıtıcısı (ketıl), mini buzdolabı, mühendislik/tıp ders kitapları, katlanır masa, ütü vb.
   - Her ilanın `visibility` (`all`, `male_dorms`, `female_dorms`, `my_dorm`) ve `listing_type` (`sale`, `rent`) alanları dolu olur.

3. **Mekan & Menü Örnekleri:**
   - Malatya'da öğrencilere uygun kafe/çalışma mekanları (ör. *Kanalboyu Kitap & Kahve Evi*) ve güncel günlük yemek menüleri temiz biçimde seed edilir.
```

## İlgili Referanslar
- `Rules/DormAndGsbRules.md`
- `Modules/Mezat/base.md`
