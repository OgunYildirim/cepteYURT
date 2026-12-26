# Prompt 18 — eFootball Mobile Turnuva Sistemi, FİNAL YOLU Fikstürü, Admin eFootball Paneli ve Ek UX İyileştirmeleri

- **Sıra:** 18
- **Bağımlılık:** `16-mezat-competitions-and-ux-refinements.md`, `17-admin-content-notifications-and-places.md`
- **Hedef Dosyalar:** `lib/features/modules/competitions_hub.dart`, `lib/features/modules/arena_ui.dart`, `lib/features/modules/efootball_store.dart`, `lib/features/modules/efootball_screens.dart`, `lib/features/admin/admin_efootball_panel.dart`, `lib/features/admin/admin_content_tab.dart`, `lib/features/modules/mezat_screens.dart`, `lib/features/modules/meals_screen.dart`, `lib/features/modules/gsb_wifi_connect_screen.dart`, `lib/features/modules/forum_screens.dart`, `lib/data/providers.dart`, `test/efootball_test.dart`, `assets/images/efootball_logo.png`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **Yarışma Arenası** içindeki **eFootball Mobile Turnuvası**nı uçtan uca canlı çalışan, turnuva ciddiyetine uygun görselliğe sahip, admin tarafından tamamen yönetilebilen bir eleme sistemine dönüştür; ek olarak Mezat, Yemek Menüsü, GSB Wi-Fi, Toplu Forum ve tema kalıcılığı iyileştirmelerini tamamla.

### 1. Yarışma Arenası Vitrin (`competitions_hub.dart`) ve eFootball Tema Paleti
- `YARIŞMA ARENASI` ana başlığı ve `YAKINDA` kartları (`Clash Royale Turnuvası`, `Yurtlar Arası Satranç`) uygulamanın mevcut `seedColor` temasında kalsın (`Kahoot` ve `PES Mobile` kartlarını kaldır).
- Yalnızca **eFootball Mobile Turnuvası** kartını (`_ArenaCard(..., efootballTheme: true)`) oyunun resmi neon paletine giydir:
  - Koyu lacivert gradyan zemin (`#060A4F → #0D189E`), camgöbeği (`#00E5FF`) ve neon pembe (`#FF2E93`) ışıltı küreleri, `assets/images/efootball_logo.png` logosu, format (`ELEME USULÜ • 1v1`), ödül dağılımı (`🥇 ... • 🥈 ... • 🥉 ...`), `count / capacity` ilerleme çubuğu, `"Kontenjan dolunca eşleşmeler başlayacaktır."` dipnotu ve tekil **`DETAY & BAŞVURU >`** bağlantısı.
- `EfootballTournamentScreen`, `EfootballMatchRoomScreen` ve tüm alt sayfalar (`showEfRules`, `_EfApplySheet`, `_showInfo`, `_pickTimes`, `_EfReportSheet`) `_efootballTheme` + `_efThemedScope` (`textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white)` + `DefaultTextStyle.merge(style: TextStyle(color: Colors.white))`) ile koyu eFootball laciverti zemin (`#060A4F`), kart yüzeyi (`#0B136B`), camgöbeği (`#00E5FF`) ve pembe (`#FF2E93`) aksanlarıyla tutarlı görünsün; `ArenaRulesList` ikon/başlık rengini `Theme.of(context).colorScheme.primary` üzerinden alsın.

### 2. Turnuva Kuralları, Başvuru ve Canlı Akış (`efootball_store.dart`, `efootball_screens.dart`)
- **Sekmeler:** Üstte `GENEL`, `EŞLEŞMELER`, `MAÇIM` kapsüllü sekme çubuğu; içerik geçişlerinde `auth_motion.dart` içindeki **`MotionReveal`** (solma + yukarı kayma + hafif büyüme) kullan.
- **Başvuru & Kurallar:**
  - Çift `BAŞVUR` veya yıldırım ikonu koyma; altta tek `BAŞVUR` butonu bulunsun.
  - `_EfApplySheet` içinde: *"Turnuva boyunca başka bir kullanıcı adı ile giriş yapamazsınız. Kullanıcı adınız eşleştiğiniz rakibe gösterilecektir."* uyarısı, **eFootball Kullanıcı Adı** alanı (turnuva boyunca değiştirilemez, aynı adla ikinci başvuru engellenir) ve `efootballRuleSections` onay kutusu.
- **Maç Saati & Oda Kurulumu (`EfootballMatchRoomScreen`):**
  - Maçlar `20:00 – 00:00` arasında oynanır; üstte/solda yer alan oyuncu **Ev Sahibi**dir.
  - 3 farklı saat önerilir; rakip birini seçer ya da **en fazla 1 kez** karşı teklif verir; `22:00`'ye kadar anlaşılamazsa maç otomatik `23:30`'a atanır.
  - Ev Sahibi belirlenen saatten itibaren en geç `10 dk` içinde **tam 8 haneli sayısal oda kodunu** girmelidir; girmezse Misafir hükmen galip sayılabilir.
  - Oda kuralları: Maç süresi **10–15 dk**, oyuncu moralleri **Mükemmel**, **Uzatmalar ve Penaltılar AÇIK**.
  - Bağlantı kopmasında karşılıklı onayla en fazla **1 kez** tekrar maç açılabilir; oylama açılış/kapanışı **+10 dk** uzar ve ikinci maç saati küçük etiketle gösterilir.
- **Oylama, SS, Şikayet & Maçtan Çekil:**
  - Oylama paneli maç saatinden `10 dk` sonra açılır, `40 dk` sonra kapanır. İki taraf aynı sonucu seçerse maç biter; süre sonunda tek taraf oy verdiyse o kabul edilir; hiç oy yoksa ikisi de elenir; zıt sonuçlarda **ekran görüntüsü (SS)** yükleme zorunludur ve karar yöneticiye düşer.
  - `MAÇ ODASINA GİT` butonunun sağ altında küçük **`Maçtan çekil`** butonu yer alır: *"Maçtan çekilirseniz maçı hükmen kaybetmiş sayılırsınız, onaylıyor musunuz?"* onayı sonrası `withdrawFromMatch` rakibi hükmen galip ilan ederek üst tura çıkarır.
  - Öğrenci tarafında hiçbir `Test:` veya `kDebugMode` geliştirme butonu görünmesin.

### 3. Simetrik "FİNAL YOLU" Eleme Ağacı & "EŞLEŞMELER" Kayan Perde Geçişi
- **`_EfootballCurtainOverlay`:** Kullanıcı **EŞLEŞMELER** sekmesine bastığında giriş ekranındaki kayan perde tarzında, `1450 ms` süren, **`AbsorbPointer`** ile dokunularak atlanamayan, neon camgöbeği/pembe küreli ve ortasında eFootball logosu + **`EŞLEŞMELER`** (`FİNAL YOLU • 1v1 ELEME`) yazan perde açılıp yukarı süzülerek fikstürü ortaya çıkarsın (`TestWidgetsFlutterBinding` ve `disableAnimations` durumunda otomatik atlanır).
- **`_BracketTab` (Simetrik Fikstür):**
  - Turnuva henüz başlamamışken (`!t.started`) dahi geçişi ve ağacı göstermek için 64 kişilik, 3 tur ilerlemiş örnek fikstür (`FİNAL YOLU (ÖRNEK 64)`) çiz; başlayınca canlı `t` ağacını kullan.
  - Sol ve sağ kanatlar ortadaki **FİNAL YOLU** başlığına ve **FİNAL** kartına birleşsin.
  - `InteractiveViewer` ile açılışta tüm 64'lü ağaç telefon ekranına tam sığacak ölçekte (`fitScale`) açılsın; iki parmakla yakınlaştırma/gezinme ve sağ üstte **`Sığdır`** reset butonu olsun.
  - Her maç kartında üst satırda ev sahibi için **ev ikonu (`Icons.home_rounded`)**, alt satırda misafir için **uçak ikonu (`Icons.flight_rounded`)** yer alsın; kazanan yeşil vurguyla, kullanıcının kendi satırı ise **altın sarısı (`Colors.amberAccent`) kapsül + koyu lacivert kalın yazı + yıldız ikonu (`★ Sen`)** ile uzaktan bile anında ayırt edilsin.

### 4. Admin eFootball Yönetim Paneli (`admin_efootball_panel.dart`, `admin_content_tab.dart`)
- `AdminContentTab` içine bekleyen itiraz+şikayet sayısını (veya `katılımcı/kontenjan`) gösteren **`eFootball Turnuvası`** kartı ekle.
- `AdminEfootballScreen` 4 sekmeden oluşsun:
  1. **Ayarlar:** Başlık/alt açıklama, ücretsiz/ücretli seçim + fiyat etiketi, kontenjan (`8/16/32/64` veya özel sayı), ödül verilecek derece sayısı (**Sadece 1.**, **İlk 2**, **İlk 3**) ve derece tutarları, `Eşleşmeleri Başlat` ve onaylı `Turnuvayı Sıfırla`.
  2. **Katılımcılar:** Arama kutusu, her oyuncunun gerçek adı + `eFootball: <kullanıcı_adı>` + durum rozeti (`Aktif` / `Şampiyon` / `Elendi`), başlamadan önce `Katılımcıyı Çıkar`.
  3. **Zıt Sonuçlar:** Her itirazlı maç için tur/maç no, ev sahibi & misafirin adları/kullanıcı adları, kimin kime oy verdiği, SS yükleme durumu ve `Kazandı` / `İkisi de Elendi` karar butonları.
  4. **Şikayetler:** Tur/maç no, şikayet eden (`@kullanıcı_adı`), şikayet edilen (`@kullanıcı_adı`), sebep & açıklama kutusu ve maçı karara bağlama / `Şikayeti Kapat` aksiyonları.

### 5. Ek UX & Kalıcılık İyileştirmeleri
- **Mezat (`mezat_screens.dart`):** İlan açarken ve ilanda gizli telefon numarası alanını kaldır (iletişim yalnızca uygulama içi sohbetten yürür); detay ekranındaki çift şikayet ikonunu tekil noktaya indir.
- **Yemek Menüsü (`meals_screen.dart`):** Gereksiz `"Değiştirmek için yıldıza dokun"` yönlendirme metnini kaldır.
- **GSB Wi-Fi (`gsb_wifi_connect_screen.dart`):** Üstte sürekli dönen mesaj yerine **`Bağlan`** butonuna basıldıktan sonra uygulama logosunun döndüğü sade bekleme görünümü sun (arka plan bağlantı mantığını değiştirme).
- **Toplu Forum (`forum_screens.dart`):** Karmaşık üst kategori şeridini sadeleştir; konu açma ve okumada hesap doğrulama kısıtını kaldır; hem konu açarken hem kalıcı yorum tercihiyle **Anonim** gönderim seçeneği sun.
- **Tema Kalıcılığı (`providers.dart`):** Seçilen tema modu, renk paleti, yazı ölçeği, köşe stili ve dil (`TR/EN`) `SharedPreferences` ile kalıcı saklanıp uygulama yeniden açıldığında korunsun.
````
