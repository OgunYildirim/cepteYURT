# 01 — Proje Genel Bakışı (`cepteYURT`)

## 1. Proje Kimliği

- **Proje Adı:** `cepteYURT` *(Malatya Yurt Öğrencileri Mobil Platformu)*
- **Depo:** `https://github.com/OgunYildirim/cepteYURT`
- **Hedef Platformlar:** Android, iOS ve Web (Flutter 3 / Dart 3)
- **Arka Uç:** Supabase (PostgreSQL, Auth OTP, Realtime, Storage, `pg_cron`)
- **Geliştirme Metodolojisi:** Prompt Driven Development (PDD)

---

## 2. Problem Tanımı

Üniversite yurtlarında yaşayan öğrenciler ve yurt yönetimi, günlük operasyonları ve topluluk yardımlaşmasını birbirine karışmış düzensiz kanallar üzerinden yürütmektedir:

1. **Dağınık iletişim:** Arıza bildirimi, yemek menüsü, çamaşırhane sırası ve duyurular kağıt panolarda veya yüzlerce kişilik WhatsApp/Telegram gruplarında kaybolmaktadır.
2. **İzlenebilirlik eksikliği:** Öğrenci açtığı arıza talebinin hangi aşamada olduğunu göremez; şikayetlerde kimliğini gizleyemez.
3. **Çamaşırhane belirsizliği:** Öğrenciler alt kata inip makineleri tek tek kontrol etmek zorunda kalır.
4. **Güvenlik ve gizlilik riskleri:** Becayiş ve kargo yardımlaşma süreçlerinde telefon numaraları veya teslimat kodları herkese açık gruplarda paylaşılır; `.edu.tr` doğrulaması olmadığı için ilgisiz kişiler gruplara katılabilir.
5. **Yurt memuru iş yükü:** Öğrenci sosyal mesajları ile resmi talepler aynı ortamda bulunduğunda yönetim yükü büyür ve blok bazlı hedefli duyuru yapılamaz.

---

## 3. Çözüm: İki Bölgeli (Dual-Zone) ve Üç Panelli Mimari

`cepteYURT`, resmi yurt süreçlerini ve öğrencilerin sosyal topluluk etkileşimlerini **hem arayüzde hem de veritabanı RLS politikalarında** kesin çizgilerle ayırır:

1. **Resmi Yurt İşlemleri Bölgesi:** Yurt müdürlüğü ile öğrenci arasındaki izlenebilir, kayıtlı, resmi süreçler (duyuru, yemek menüsü/puanlama/oylamalar/talepler, fotoğraflı arıza & anonim şikayet biletleri, yurt konum rehberi, ulaşım/ring saatleri, salt-okunur kantin fiyat listesi).
2. **Öğrenci Meydanı Bölgesi (Memurlara Kapalı):** Yalnızca `.edu.tr` doğrulamalı öğrencilerin erişebildiği sosyal yaşam ve yardımlaşma alanı (canlı 1–17 çamaşırhane takibi, becayiş ve otomatik çapraz eşleşme, ikinci el, yol arkadaşı, ortak sipariş, 24 saatlik ödünç, teslim kodu gizli kargo yardımlaşma, oyun & spor odaları, yetenek/destek, Malatya mekan önerileri).
3. **Yönetim Katmanı (İki Ayrı Panel):**
   - **Yurt Memuru Paneli (`StaffShell`):** Sosyal alanları hiç görmez; yalnızca görevli olduğu yurdun resmi taleplerini, duyurularını, arızalı çamaşır makinelerini ve yemek/kantin bilgilerini yönetir.
   - **Sistem Yöneticisi Paneli (`AdminShell`):** Tüm 7 yurt üzerinde genel istatistikleri izler, yurt/koordinat/kapasite bilgilerini yönetir, kullanıcı rollerini ve personel davetlerini (`staff_invites`) merkezden kontrol eder ve şikayet edilen ilanları modere eder.

---

## 4. Kapsam: Malatya’daki 7 Öğrenci Yurdu

| # | Kod (Demo / Seed) | Yurt Adı | Tür | Açık Adres | İlçe / İl | Telefon | Koordinat (Lat, Lng) | Makine |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `dorm-1` / `...0001` | **Eşref Bitlis Kız Öğrenci Yurdu** | Kız (`kiz`) | Bulgurlu Mah. Cuma Sok. No: 12-14 | Battalgazi / Malatya | `0422 502 09 94` | `38.3325, 38.4361` | 17 |
| 2 | `dorm-2` / `...0002` | **Malatya Kız Öğrenci Yurdu** | Kız (`kiz`) | Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7 | Battalgazi / Malatya | `0422 341 05 08` | `38.3362, 38.4290` | 15 |
| 3 | `dorm-3` / `...0003` | **Gözde Kız Öğrenci Yurdu** | Kız (`kiz`) | Orduzu Mah. Kanyon Cad. Beydağı Öğrenci Yurdu Müdürlüğü Blok No: 17/1 | Battalgazi / Malatya | *(İletişim bilgisi tanımlanacak)* | `38.3390, 38.4420` | 14 |
| 4 | `dorm-4` / `...0004` | **İlhan Akıncı Erkek Öğrenci Yurdu** | Erkek (`erkek`) | Üniversite Mah. Üniversite Bulvarı No: 5 | Battalgazi / Malatya | `0422 503 00 71` | `38.3340, 38.4320` | 17 |
| 5 | `dorm-5` / `...0005` | **Beydağı A Blok Erkek Öğrenci Yurdu** | Erkek (`erkek`) | Orduzu Mah. Elazığ Bulvarı No: 7 (A Blok) | Battalgazi / Malatya | `0422 371 16 71` | `38.3408, 38.4455` | 17 |
| 6 | `dorm-6` / `...0006` | **Beydağı B Blok Erkek Öğrenci Yurdu** | Erkek (`erkek`) | Orduzu Mah. Elazığ Bulvarı No: 7 (B Blok) | Battalgazi / Malatya | `0422 371 16 71` | `38.3412, 38.4465` | 17 |
| 7 | `dorm-7` / `...0007` | **Battalgazi Erkek Öğrenci Yurdu** | Erkek (`erkek`) | Bulgurlu Mah. Elazığ Bulvarı No: 83 | Battalgazi / Malatya | `0422 311 11 45` | `38.3385, 38.4395` | 17 |

> **Önemli İş Kuralı:** Becayiş ilanları `dorm_type` (`kiz` / `erkek`) alanına göre hem istemcide hem de PostgreSQL RLS katmanında izole edilir. Kız yurtları öğrencileri yalnızca kız yurtlarını, erkek yurtları öğrencileri yalnızca erkek yurtlarını görür.

---

## 5. Kapsam Dışı (Out of Scope)

- Ayrı bir **kantinci kullanıcı rolü** bulunmamaktadır; kantin fiyat listesi memur/yönetici tarafından güncellenen salt-okunur bilgi ekranıdır.
- Uygulama içi **ödeme/tahsilat (sanal POS)** yoktur; ikinci el, yol arkadaşı ve ortak sipariş süreçleri yalnızca eşleştirme ve güvenli iletişim sağlar.
- Resmi GSB/KYK e-Devlet izin onay entegrasyonu bulunmaz; **İzin Sayacı** öğrencinin kendi kişisel takip aracıdır.
- Gerçek zamanlı GPS araç/ring takibi yoktur; ulaşım ekranı tarife bazlı geri sayım gösterir.

---

## 6. Faz Planı ve Mevcut Durum

- **Vize Aşaması (Tamamlandı):** Tüm 28 ekran, 18 hizmet modülü, 33 tablolu Supabase SQL göç dosyaları, 3 izole rol paneli (`StudentShell`, `StaffShell`, `AdminShell`), ayrı giriş ekranları (`LoginScreen`, `StaffLoginScreen`), 6 güncel yurt, `DemoBackend`, widget testleri ve PDD dokümantasyonu.
- **Final Aşaması (Canlıya Geçiş):** Canlı Supabase projesi kurulumu, gerçek SMTP `.edu.tr` OTP testi, çok cihazlı Realtime çamaşırhane/becayiş testleri, Firebase Cloud Messaging (FCM) push bildirimi bağlantısı ve Android/iOS yayın derlemesi.
