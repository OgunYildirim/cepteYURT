# Prompt 10 — İzole Sistem Yöneticisi Paneli (`AdminShell`)

- **Sıra:** 10 / 13
- **Bağımlılık:** `02-database-implementation.md`, `03-authentication-and-roles.md`
- **Hedef Dosya:** `lib/features/admin/admin_shell.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **YALNIZCA `UserRole.admin` (Sistem Yöneticisi)** rolü için `StaffShell`’den tamamen ayrı **4 sekmeli Merkezi Yönetim Paneli (`AdminShell`)** geliştir.

### 1. Görsel Kimlik ve İskelet
- `AppBar` arka planı Koyu Antrasit `#1C1917`, beyaz metin; alt başlıkta `"cepteYURT Sistem Yöneticisi • [email]"`.
- Alt menü (`NavigationBar`, Kayısı `#F59E0B` seçili ikon): `Genel Bakış`, `Yurtlar`, `Yetki & Rol`, `Moderasyon`.
- Sağ üstte Bildirimler ikonu ve onaylı Çıkış butonu.

### 2. Sekme 1 — Genel Bakış & İstatistik (`_AdminOverviewTab`)
- Üst özet kartında 2 satır metrik kutuları (`_MetricBox`):
  - Satır 1: `Toplam Talep`, `Arıza`, `Şikayet`, `Çözüm %`.
  - Satır 2: `Yurt Sayısı`, `Kayıtlı Kişi`, `Açık Rapor`.
- **Yurt Bazlı Talep Dağılımı:** 7 yurdun her biri için `K`/`E` avatarı, makine sayısı ve o yurda ait talep sayısı.
- **Son Gelen Talepler (Tüm Yurtlar):** Son 5 talep + tıklanınca `TicketDetailScreen(staffView: true)`.

### 3. Sekme 2 — Yurtlar & Kapasite (`_AdminDormsTab`)
- 7 yurdun tamamını listele (`Kız`/`Erkek`, makine sayısı, tam adres).
- **Yeni Yurt** `FloatingActionButton` (`createDorm`) ve her yurt için düzenleme butonu (`updateDormAdmin`): ad, adres, ilçe, enlem/boylam, danışma telefonu, en yakın durak ve çamaşır makinesi sayısı (`1–60`).

### 4. Sekme 3 — Kullanıcı, Rol & Personel Davetleri (`_AdminUsersTab`)
- Üstte `SegmentedButton`: **Kullanıcılar & Roller** / **Personel Davetleri**.
- **Kullanıcılar & Roller:** `ChipBar<UserRole?>` (`Tümü / Öğrenci / Yurt Memuru / Yönetici`); her kartta rol rozeti, yurt adı, `ENGELLİ` uyarısı ve düzenle diyaloğu (`adminUpdateUser`: rol değiştirme, yurt değiştirme, hesabı engelle/aç).
- **Personel Davetleri:** `staff_invites` listesi + silme onayı (`deleteStaffInvite`) + `Personel Davet Et` FAB (`inviteStaff`: kurumsal e-posta, ad soyad, rol, memursa görevli olduğu yurt).

### 5. Sekme 4 — Moderasyon & Raporlar (`_AdminModerationTab`)
- `reports` tablosundaki kayıtları tür (`Becayiş İlanı / Topluluk İlanı / Mekan Önerisi / Kullanıcı`) ve durum (`Açık / Kapatıldı`) rozetiyle listele.
- Açık raporlarda **`İlanı Kaldır`** (ilgili kaydı `removed`/sil + raporu `resolved` yap) ve **`Sorun Yok (Kapat)`** (`dismissed`) butonları.
````
