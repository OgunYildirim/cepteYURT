# 02 — Fonksiyonel ve Fonksiyonel Olmayan Gereksinimler

## 1. Fonksiyonel Gereksinimler (FR)

### A. Kimlik Doğrulama, GSB Wi-Fi İlk Kayıt, Profil ve Rol Yönlendirme
- **FR-001 (v2):** Öğrenci **ilk defa kayıt olurken** herhangi bir geçerli e-posta adresi, **şifre (≥6 karakter)** ve **şifre tekrarı** girebilmelidir; `.edu.tr` zorunlu değildir ancak isteyen öğrenci profil ekranından isteğe bağlı olarak `.edu.tr` doğrulaması yapabilmelidir.
- **FR-002:** Kayıt sırasında öğrenci e-postasına gönderilen **6 haneli tek kullanımlık doğrulama kodu (OTP)** onaylandığında hesap `is_verified = true` ve `registered_via_gsb = true` statüsü kazanmalı; e-posta `.edu.tr` ise `is_edu_verified = true` otomatik verilmelidir.
- **FR-003:** İlk girişte profili eksik olan öğrenci zorunlu kurulum ekranına (`ProfileSetupScreen`) yönlendirilerek Ad-Soyad, Bölüm, Sınıf, Yurt (7 yurttan biri), Blok ve isteğe bağlı Oda Tipi / Oda No seçmelidir.
- **FR-004:** Yurt memurları ve sistem yöneticileri öğrenci kayıt ekranını kullanamamalı; ayrı **Personel / Yönetici Girişi (`StaffLoginScreen`)** ekranından **GSB Wi-Fi veya `.edu.tr` kısıtı olmadan**, sistem yöneticisinin atadığı **kullanıcı adı (veya kurumsal e-posta) + şifre** ile doğrudan giriş yapabilmelidir.
- **FR-005:** `AuthGate`, giriş yapan kullanıcının `profiles.role` değerine göre `StudentShell`, `StaffShell` veya `AdminShell` arayüzünden **yalnızca birini** açmalıdır.
- **FR-006:** Kullanıcı kendi rolünü (`role`), doğrulama durumunu (`is_verified`), engel durumunu (`is_blocked`), `username` değerini, GSB Wi-Fi kayıt damgasını (`registered_via_gsb`, `registered_wifi_ssid`, `registered_ip`) veya memurun görevli olduğu yurdu (`dormitory_id`) kendi kendine değiştirememelidir.
- **FR-049 (GSB Wi-Fi + Malatya Konum İlk Kayıt Kısıtı — v2):** Öğrenciler **yalnızca ilk kayıt** aşamasında yurt **GSB Wi-Fi** ağına (`GSBWIFI`, `KYKWIFI` vb.) bağlı olmalı **ve** cihaz konumu **Malatya** sınırları içinde (`37.80 ≤ lat ≤ 39.20`, `37.15 ≤ lng ≤ 39.15`) doğrulanmalıdır. Aksi halde ilk kayıt engellenmelidir.
- **FR-050 (Ağ Bağımsız Tekrar Giriş):** GSB Wi-Fi üzerinden bir kez kayıt olup OTP doğrulamasını tamamlayan öğrenci, **sonraki tüm girişlerinde** mobil veri, ev Wi-Fi veya herhangi bir harici ağdan e-posta + şifre ile giriş yapabilmelidir.

### B. Ana Sayfa, Hizmetler ve Navigasyon
- **FR-007:** Öğrenci alt gezinme çubuğu 4 sekmeden oluşmalıdır: *Ana Sayfa*, *Hizmetler*, *Meydan*, *Profil*.
- **FR-008:** Ana Sayfa sırasıyla üst karşılama kartı (yurt, blok, oda, bildirim rozeti), öne çıkan/acil duyuru kaydırıcısı, canlı çamaşırhane & sonraki ring özeti, saate göre otomatik değişen günün yemeği şeridi (10:00 öncesi kahvaltı, 10:00–21:00 akşam, 21:00 sonrası yarının kahvaltısı), sabitlenen en fazla 4 kısayol ve son duyurular akışını içermelidir.
- **FR-009:** Hizmetler ekranı 18 modülü *Resmi Yurt İşlemleri* (7), *Öğrenci Meydanı* (10) ve *Kişisel* (1) grupları altında iki sütunlu ızgarada listelemeli ve metin araması desteklemelidir.
- **FR-010:** Öğrenci her hizmet kartının köşesindeki pin ikonu ile **en fazla 4 kartı** Ana Sayfa’ya sabitleyebilmeli; seçim `profiles.pinned_modules` dizisinde saklanmalıdır.
- **FR-011:** Öğrenci Meydanı sekmesi yurt memurlarına tamamen kapalı olmalı; `Becayiş`, `İkinci El`, `Yol Arkadaşı`, `Ortak Sipariş`, `Ödünç & Acil`, `Kargo`, `Oyun & Spor`, `Yetenek & Mekan` alanlarını barındırmalıdır.
- **FR-012:** Profil sekmesi Dijital Öğrenci Kartı, canlı talep özetleri, hareketlerim menüsü, Açık/Koyu tema anahtarı ve kategori bazlı bildirim tercihlerini (`announcements`, `tickets`, `swaps`, `meal_reminder`) sunmalıdır.

### C. Resmi Yurt İşlemleri
- **FR-013 (Konum Rehberi):** 7 yurdun tamamının açık adresi, yurt tipi, danışma telefonu, en yakın durak bilgisi listelenmeli; tek dokunuşla adresi kopyalama, harita uygulamasında yol tarifi açma, paylaşma ve arama başlatma aksiyonları çalışmalıdır.
- **FR-014 (Duyurular):** Öğrenci yalnızca kendi yurduna ve (`target_block_ids` boş değilse) kendi bloğuna yönelik duyuruları kategoriye göre filtreleyerek görmelidir.
- **FR-015 (Yemek Menüsü):** Öğrenci 7 günlük kahvaltı ve akşam yemeği listesini kalori/not bilgisiyle görüntülemelidir.
- **FR-016 (Yemek Puanlama):** Öğrenci yemek gününde ve geçmiş günlerde öğün başına **en fazla 1 kez** 1–5 yıldız oy kullanabilmelidir (`PRIMARY KEY (meal_id, user_id)`).
- **FR-017 (Katılım Oylaması):** Öğrenci *"Yemekhaneden Yedim / Dışarıdan Yedim"* oyunu güncelleyebilmeli; canlı yüzde dağılımı hem öğrenciye hem memura görünmelidir.
- **FR-018 (Menü Talepleri):** Öğrenci yemek önerisi ekleyebilmeli, diğer öğrenciler `+1` destek verebilmeli ve liste destek sayısına göre azalan sıralanmalıdır.
- **FR-019 (Arıza Bildirimi):** Kategori (Isınma, Sıcak Su, Elektrik, Wi-Fi, Mobilya, Temizlik), açıklama ve en fazla 3 fotoğraf ile talep açılabilmeli; **oda numarası zorunlu** olmalıdır.
- **FR-020 (Şikayet & Anonimlik):** Kategori (Yemekhane, Güvenlik, Ortak Alanlar, Yönetim, Diğer) ile bildirim açılabilmeli; yalnızca bu türde *"Kimliğimi memura gizle"* seçeneği sunulmalı ve aktifken memur ekranında ad ile oda numarası `NULL` olarak gizlenmelidir.
- **FR-021 (Bilet Zaman Çizelgesi):** Her talep 4 aşamadan (`iletildi` → `inceleniyor` → `isleme_alindi` → `cozuldu`) geçmeli; öğrenci kronolojik yanıtları görebilmeli ve kapanmamış talebine ek not ekleyebilmelidir.
- **FR-022 (Ulaşım & Ring):** Hafta içi / hafta sonu ayrımı ile sefer saatleri listelenmeli ve bugünün sekmesinde sonraki sefere kalan süre canlı hesaplanmalıdır.
- **FR-023 (Kantin Fiyat Listesi):** Öğrenciler kategorili fiyat listesini ve son güncelleme tarihini salt-okunur görüntülemelidir.

### D. Çamaşırhane Takibi (1–17)
- **FR-024:** Her yurdun `laundry_machine_count` değerine göre 1’den N’e kadar numaralandırılmış makineler tetikleyici ile otomatik oluşturulmalı ve canlı akışla (`Realtime`) güncellenmelidir.
- **FR-025:** Her makine *Boş*, *Dolu (Kalan: X sa Y dk)*, *Bitti* veya *Arızalı* durumlarını renk ve metinle göstermelidir; durum filtresi (`Tümü / Boş / Dolu / Arızalı`) bulunmalıdır.
- **FR-026:** Öğrenci boş makineye 10–240 dakika arası süre girerek yıkama başlatabilmeli; **aynı anda en fazla 1 makineyi** (`app_settings.laundry_max_per_user`) kilitleyebilmelidir.
- **FR-027:** Dolu bir makineye dokunan diğer öğrenciler *"Bittiğinde Bildir"* hatırlatıcısı açabilmeli; süre dolduğunda makineyi başlatan öğrenciye bildirim gitmeli ve 10 dk bekleme (`laundry_grace_minutes`) sonunda makine otomatik *Boş* olmalıdır.

### E. Öğrenci Meydanı & Topluluk
- **FR-028 (Becayiş):** Kullanıcı başına en fazla 1 aktif becayiş ilanı açılabilmeli; hedef yurtlar kullanıcının yurt tipi (`kiz` / `erkek`) ile eşleşmelidir.
- **FR-029 (Otomatik Çapraz Eşleşme):** A→B ilanı eklendiğinde B→A aktif ilanları `on_swap_listing_created` tetikleyicisiyle taranmalı, `swap_matches` kaydı açılmalı ve iki tarafa bildirim gönderilmelidir.
- **FR-030 (Becayiş İletişim & Kapanış):** Telefon numarası herkese açık yayınlanmaz; talep onaylanınca 1-1 sohbet açılır; *"Eşleşme Tamamlandı"* işaretlendiğinde her iki ilan otomatik `matched` (arşiv) durumuna geçer.
- **FR-031 (İkinci El & Yetenek):** Fotoğraflı (en fazla 3), ücretsiz/ücretli ayrımı olan ilanlar açılabilmeli ve onaylı iletişim başlatılabilmelidir.
- **FR-032 (Yol Arkadaşı, Ortak Sipariş, Oyun & Spor):** Kontenjanlı ilanlar açılabilmeli; katılımcı anında grup sohbetine eklenmeli; kontenjan dolunca veya süre geçince ilan otomatik kapanmalıdır (`join_post`).
- **FR-033 (Ödünç & Acil İhtiyaç):** Aynı yurttaki öğrencilere açık olup 24 saat sonra otomatik yayından kalkmalıdır.
- **FR-034 (Kargo Yardımlaşma):** Teslimat kodu (`delivery_code`) herkese açık ilan ekranında **asla görünmemeli**, yalnızca ilan sahibi *"Ben Alabilirim"* talebini onayladığında özel sohbette paylaşılmalıdır.
- **FR-035 (Malatya Mekan Önerileri):** Etiket filtreleri (`sessiz_ders`, `uygun_yemek`, `gece_acik`, `sosyal`), 1–5 yıldız oylama, ulaşım notu, harita bağlantısı ve *"Öğrenci İndirimi Var"* rozeti desteklenmelidir.
- **FR-036 (Moderasyon Şikayeti):** Herhangi bir becayiş veya topluluk ilanı kullanıcı tarafından gerekçesiyle `reports` tablosuna bildirilebilmelidir.

### F. Sohbet, Bildirim ve Kişisel Araçlar
- **FR-037:** Sohbet mesajları yalnızca ilgili `conversation_members` üyeleri tarafından okunup yazılabilmelidir; engellenen (`is_blocked = true`) kullanıcı mesaj gönderemez.
- **FR-038:** Bildirim merkezi okunmamış sayacını canlı göstermeli ve açılışta tümünü okundu işaretleyebilmelidir.
- **FR-039:** İzin Sayacı öğrencinin yıllık kotasını, kullandığı izin aralıklarını, kalan gününü ve yurt son giriş saati hatırlatıcısını (`curfew_reminder`) yalnızca kendisine özel saklamalıdır.
- **FR-040:** Kişisel notlar CRUD işlemlerini desteklemeli ve yalnızca sahibi tarafından görülmelidir.

### G. Yurt Memuru Paneli (`StaffShell`)
- **FR-041:** Memur yalnızca görevli olduğu yurda ait arıza ve şikayetleri (durum, kategori, blok, oda/ad araması) görüntüleyip fotoğrafları imzalı URL ile açabilmeli ve `staff_respond_ticket` ile yanıtlayabilmelidir.
- **FR-042:** Memur kendi yurdu veya seçili bloklar için duyuru (acil/öne çıkan/görselli) oluşturup düzenleyip silebilmeli; arızalı çamaşır makinelerini `arizali` / `bos` durumuna alabilmelidir.
- **FR-043:** Memur kendi yurdunun günlük/haftalık yemek menüsünü, katılım/puan raporlarını, en çok destek alan menü taleplerini ve kantin fiyat listesini yönetebilmeli; ayrıca danışma iletişim bilgilerini güncelleyebilmelidir.

### H. Sistem Yöneticisi Paneli (`AdminShell`)
- **FR-044:** Yönetici tüm 7 yurt için toplam talep, arıza/şikayet dağılımı, çözüm oranı ve yurt bazlı yoğunluk istatistiklerini görebilmelidir.
- **FR-045:** Yönetici yeni yurt ekleyebilmeli; mevcut yurtların ad, adres, koordinat, telefon, durak ve çamaşır makinesi kapasitesini güncelleyebilmelidir.
- **FR-046:** Yönetici kayıtlı kullanıcıları role göre filtreleyip görüntüleyebilmeli, rol değiştirebilmeli, bağlı yurdunu güncelleyebilmeli ve hesabı engelleyip açabilmelidir (`is_blocked`).
- **FR-047:** Yönetici `staff_invites` tablosuna yeni personel/yönetici daveti ekleyip silebilmelidir.
- **FR-048:** Yönetici `reports` tablosundaki açık şikayetleri inceleyerek ilgili ilanı yayından kaldırabilmeli (`status = 'removed'`) veya şikayeti kapatabilmelidir.

### I. Günlük Yemekhane Yorumları
- **FR-051:** Yemek menüsü ekranının en altında yalnızca öğrencilere açık günlük yemekhane yorum bölümü bulunmalıdır. Sabah kahvaltısı yorumları **06:00–16:00**, akşam yemeği yorumları **16:00–23:00** (`Europe/Istanbul`) saatleri arasında görünmeli ve yoruma açık olmalıdır. Diğer saatlerde yorumlar gizlenmeli ve yazmaya kapatılmalıdır; ertesi gün yeni tarihle otomatik açılmalıdır. Öğrenci kendi yorumunu silebilmelidir.

### J. Öğrenciler Arası Toplu Forum
- **FR-052:** Yalnızca aktif öğrencilerin görebildiği (memura RLS ile `0` satır dönen) toplu forum alanı bulunmalıdır. Öğrenciler kategori, başlık, açıklama ve süre (`1–3 gün`, **maksimum 3 gün**) belirleyerek form açabilmeli; diğer öğrenciler öneri/tavsiye/yorum yazabilmeli veya mevcut yorumlara doğrudan cevap verebilmelidir (`parent_comment_id`). Süresi dolan formlar otomatik kapanıp gizlenmeli ve silinmelidir; kullanıcı kendi formunu ve yorumunu istediği zaman silebilmelidir.

### K. Öğrenciler Arası Mezat (Satılık & Kiralık)
- **FR-053:** Ana sayfada `Mezat` kart widget’ı ve Öğrenci Meydanı’nda yalnızca öğrencilere açık Mezat sekmesi bulunmalıdır. Öğrenciler eşyalarını **Satılık** veya **Kiralık** olarak listeleyebilmeli; ilan açarken **telefon numarası zorunlu** olmalı ancak gizlilik gereği `mezat_contacts` özel tablosunda tutulup herkese açık listelenmemelidir. Diğer öğrenciler ilanları inceleyip uygulama içi **mesajlaşma** ile satıcı/kiralayanla iletişime geçebilmelidir.

### L. Canlı Malatya Nöbetçi Eczane
- **FR-054:** Ana sayfada ve Hizmetler kataloğunda yer alan **`Malatya Nöbetçi Eczane`** kart widget’ı ve detay ekranı, internetten **canlı** olarak (`malatyaeczaciodasi.org.tr/nobetci-eczaneler` birincil, `malatya.eczaneleri.org` yedek; sahte/statik veri olmadan) güncel nöbetçi eczaneleri çekip ad, ilçe, adres, telefon ve saat bilgisiyle listelemeli; tek tıkla arama, Google Maps konum/yol tarifi, kopyalama ve paylaşma aksiyonları sunmalıdır.

### M. Otomatik GSB Wi-Fi Bağlantı Widget’ı
- **FR-055:** Ana sayfada ve Hizmetler kataloğunda yer alan **`Otomatik GSB Wi-Fi`** widget’ı, kullanıcıyı gecikmeden resmi `https://wifi.gsb.gov.tr/` giriş sayfasına yönlendirmeli; ilk girişte alınan T.C. Kimlik No ve şifre yalnızca cihaz içinde **Android KeyStore (`AES/GCM`)** ile şifrelenerek saklanmalı (sunucuya asla gönderilmemeli), bekleme aşamasında akan bilgilendirici mesajlar gösterilmeli ve kullanıcı dilediğinde kayıtlı bilgileri silebilmelidir.

---

## 2. Fonksiyonel Olmayan Gereksinimler (NFR)

- **NFR-001 (Güvenlik):** İstemci tarafında buton gizlemek yeterli kabul edilmez; tüm yetkilendirme PostgreSQL RLS ve `SECURITY DEFINER` RPC fonksiyonlarında uygulanır.
- **NFR-002 (Gizlilik):** Telefon numaraları ve kargo teslimat kodları herkese açık alanlarda yayınlanmaz; anonim şikayet kimliği veritabanı görünümünde (`staff_tickets`) maskelenir.
- **NFR-003 (Performans & Canlılık):** Çamaşırhane, sohbet, bildirim, duyuru ve ilan akışları `supabase_realtime` WebSocket üzerinden anlık güncellenir.
- **NFR-004 (Durum Yönetimi & UX):** Tüm asenkron ekranlar tutarlı `AsyncView` bileşeni ile **Loading**, **Error (tekrar dene butonlu)** ve **Empty State** durumlarını yönetir.
- **NFR-005 (Responsive Tasarım):** Dar telefon ekranlarından (360px) geniş tablet/web görünümlerine taşma (`RenderFlex overflow`) olmadan uyum sağlar.
- **NFR-006 (Dil ve Yerelleştirme):** Tüm arayüz, tarih, para birimi (`₺`) ve doğrulama mesajları `tr_TR` standardındadır.
- **NFR-007 (Tema Desteği):** Material 3 uyumlu Açık ve Koyu tema (`ThemeModeNotifier`) desteklenir.
- **NFR-008 (Sırların Korunması):** Supabase URL ve anahtarı kaynak koda sabit yazılmaz; `--dart-define` ile derleme zamanında enjekte edilir.
