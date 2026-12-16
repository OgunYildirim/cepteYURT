# Prompt 11 — Kişisel Araçlar ve Malatya Mekan Önerileri

- **Sıra:** 11 / 13
- **Bağımlılık:** `04-student-shell-home-services.md`
- **Hedef Dosyalar:** `lib/features/modules/leave_screen.dart`, `lib/features/modules/places_screen.dart`

---

## Kopyala-Yapıştır AI Prompt’u

````markdown
`00-master-context.md` kurallarına uyarak **cepteYURT** içindeki kişisel takip araçlarını (`leave_screen.dart`) ve **Malatya Mekan Önerileri** modülünü (`places_screen.dart`) oluştur.

### 1. İzin Sayacı & Notlarım (`leave_screen.dart`)
2 sekme: **İzin Sayacı** ve **Notlarım**.
- **İzin Sayacı:**
  - Yıllık kalan izin günü kartı (`displaySmall` büyük sayaç, `LinearProgressIndicator`, kullanılan gün, dokunarak düzenlenebilen yıllık hak `leave_quota_days`).
  - **Yurt Son Giriş Saati Hatırlatıcısı:** `showTimePicker` ile `HH:mm` formatında kaydedilen `curfew_reminder` kartı.
  - `İzin ekle` FAB: `showDateRangePicker(locale: Locale('tr','TR'))` → `leave_entries` tablosuna kayıt.
  - Geçmiş izin listesi ve silme butonu.
- **Notlarım:**
  - Üstte hızlı not ekleme `TextField` + `+` ikonu.
  - `personal_notes` listesi ve silme butonu (RLS: yalnızca sahibi görebilir).

### 2. Malatya Mekan Önerileri (`places_screen.dart`)
- `embedded` parametresi desteklesin (hem tek ekran hem `SquareScreen` sekmesi içinde çalışsın).
- Etiketler (`placeTags`): `sessiz_ders` (*Sessiz Ders Çalışma*), `uygun_yemek` (*Uygun Fiyatlı Yemek*), `gece_acik` (*Gece Açık*), `sosyal` (*Sosyal / Kafe*).
- Üstte `ChipBar<String?>` etiket filtresi (`Tümü` + 4 etiket).
- Mekan kartı: ad, ortalama puan + oy sayısı, etiket rozetleri, varsa yeşil `"Öğrenci İndirimi Var"` rozeti, açıklama, yurttan ulaşım notu (otobüs/trambüs), 1–5 yıldız etkileşimli oylama (`place_votes` upsert) ve Google Maps `Harita` butonu.
- `Mekan Öner` FAB → ad, çoklu `FilterChip` etiketler (en az 1 zorunlu), açıklama, adres/semt, ulaşım notu ve `"Öğrenci indirimi var"` anahtarı.
````
