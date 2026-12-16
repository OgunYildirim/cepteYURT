# Prompt 12 — `cepteYURT` Markalaşması, 7 Yurt Düzeltmesi ve Arayüz Ayrımı

- **Sıra:** 12 / 13
- **Bağımlılık:** `01`–`11` arası prompt’lar
- **Hedef Dosyalar:** `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `web/index.html`, `web/manifest.json`, `supabase/seed.sql`, `lib/data/demo_backend.dart`, `lib/main.dart`, `lib/features/auth/*`, `lib/features/staff/*`, `lib/features/admin/*`

---

## Geliştiricinin Verdiği Gerçek Prompt’lar (Ham)

- **Prompt 18 (`2026-12-16`):** Yurt adlarının gerçek Malatya yurtlarıyla güncellenmesi, öğrenci/memur/yönetici panellerinin ayrılması ve profesyonel PDD dokümantasyonu (`docs/05-promptlar/00-kullanici-prompt-gunlugu.md`).
- **Prompt 20 (`2026-12-16`):** PDD klasörlerinin anlamına göre bölünmesi ve `Battalgazi Erkek Öğrenci Yurdu` eklenmesi.
- **Prompt 23 (`2026-12-16`):** *"ekranda demo yazılı hiçbir şey kalmasın bak bu yazdığım her şeyi pdd ye ekle yani ben bu projeyi yaparken buralara hangi promtları yazdım bunlar bilinmeli anladın mı ."*

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
Mevcut projeyi canlıya geçiş öncesi gözden geçirerek aşağıdaki 4 yapısal güncellemeyi eksiksiz uygula; uygulamanın ana işlevinin dışına çıkma ve eski yurt/marka kalıntısı bırakma:

### 1. Uygulama Markasını `cepteYURT` Olarak Güncelle
- `MaterialApp.title`, `LoginScreen`, `StaffLoginScreen`, `AdminShell` alt başlığı, `AndroidManifest.xml` (`android:label`), `ios/Runner/Info.plist` (`CFBundleDisplayName`), `web/index.html` (`<title>`, `apple-mobile-web-app-title`, description) ve `web/manifest.json` (`name`, `short_name`, `theme_color: #0F766E`) alanlarını `cepteYURT` olarak güncelle.

### 2. Yurt Envanterini Gerçek 7 Malatya Yurdu İle Güncelle
Eski 4 yurdu kaldırıp hem `supabase/seed.sql` hem `lib/data/demo_backend.dart` içinde şu 7 yurdu tanımla:
1. `Eşref Bitlis Kız Öğrenci Yurdu` (`kiz`)
2. `Malatya Kız Öğrenci Yurdu` (`kiz`)
3. `Gözde Kız Öğrenci Yurdu` (`kiz`)
4. `İlhan Akıncı Erkek Öğrenci Yurdu` (`erkek`)
5. `Beydağı A Blok Erkek Öğrenci Yurdu` (`erkek`)
6. `Beydağı B Blok Erkek Öğrenci Yurdu` (`erkek`)
7. `Battalgazi Erkek Öğrenci Yurdu` (`erkek`)
- Demo öğrencisinin ve demo memurunun cinsiyet/yurt eşleşmesinin tutarlı olmasını sağla (`İlhan Akıncı Erkek Öğrenci Yurdu`).
- Becayiş demo verisine hem erkek yurtları arası hem kız yurtları arası ilanlar ekleyerek cinsiyet izolasyonunu doğrula.

### 3. Üç Paneli ve Giriş Ekranlarını Kesin Olarak Ayır
- Öğrenci (`LoginScreen`) ve Personel/Yönetici (`StaffLoginScreen`) girişlerini iki ayrı ekrana böl.
- `StaffShell` içinden tüm `isAdmin` dallanmalarını, yönetici sekmesini ve yurt seçiciyi kaldır; yalnızca `UserRole.staff` için 3 sekmeli ve `#1E3A5F` lacivert-slate kimlikli görev paneli olarak bırak.
- `StaffTicketsTab` içine `dormId` parametresi ekle ve biletleri `t.dormitoryId == widget.dormId` ile sıkı filtrele.
- `UserRole.admin` için tamamen ayrı `lib/features/admin/admin_shell.dart` (`AdminShell`) oluştur: 4 sekme (`Genel Bakış`, `Yurtlar`, `Yetki & Rol`, `Moderasyon`), `#1C1917` antrasit kimlik, yeni yurt ekleme ve kullanıcı rol/engel/davet yönetimi ekle.
- Artık kullanılmayan `lib/features/staff/staff_admin.dart` dosyasını sil.
- Uygulama doğrudan gerçek `LoginScreen` ile açılır; ekranların hiçbirinde `DEMO:`, `Demo Modu`, `Canlı Önizleme`, `Demo doğrulama kodu`, `Demo öğrenci/personel hesabı` veya `Simülasyon` yazısı/şeridi yer almaz.
- Üstte rol değiştirme bandı (`_DemoRoleBanner`) gösterilmez; her rol paneli (`StudentShell`, `StaffShell`, `AdminShell`) kendi `Çıkış Yap` düğmesiyle kapanır.

### 4. Doğrulama
- Tüm kaynak kodlarda eski marka/yurt adı veya ölü import kalmadığını grep ile doğrula.
- `dart analyze` sıfır sorun vermeli ve `flutter test` tüm panelleri + 7 yurdu doğrulamalı.
````
