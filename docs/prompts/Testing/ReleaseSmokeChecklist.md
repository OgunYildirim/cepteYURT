# PDD Test Promptu — `ReleaseSmokeChecklist.md` (Canlıya Çıkış Uçtan Uca Kontrol Listesi)

## Amaç
Her yeni sürüm veya APK/Web yayını öncesinde Öğrenci ve Admin akışlarının canlı Supabase ve MOTAŞ üzerinde eksiksiz çalıştığını doğrulamak.

## PDD Kontrol Listesi
```text
Canlıya çıkış öncesi aşağıdaki adımları uçtan uca test et:

1. **Kimlik & Profil:**
   - [ ] Malatya konum doğrulaması + 11 yurttan seçim + kayıt sonrası form alanlarının temizlenmesi.
   - [ ] Profil düzenlemeden yurt değişim talebi gönderme ve Admin panelinden onaylama.
   - [ ] Dijital öğrenci kartında gereksiz "Talep Et" butonunun olmaması.

2. **Ulaşım & Resmi Hizmetler:**
   - [ ] Ulaşıma girildiğinde en yakın durak ve canlı araçların ön-yüklemeden hemen gelmesi, yenilemenin max 2–3 sn sürmesi.
   - [ ] Gerçek plaka (yıldızsız), hız (`km/s`), ETA sıralaması (`Şimdi` → `dk` → `Bitti` en altta) ve `retinaMode` net harita.
   - [ ] Yemek menüsü tarih renklerinin hem açık hem koyu temada net okunması.

3. **Meydan, Sohbet & Moderasyon:**
   - [ ] Forum konu/yorum/yanıt şikayeti, Mezat & Mekan şikayeti ve Sol Drawer -> Engellenen Kullanıcılar yönetimi.
   - [ ] Meydan sağ üst sohbet ikonunda okunmamış mesaj rozeti ve sohbet açılınca rozetin temizlenmesi.
   - [ ] Tüm şikayetlerin Admin paneline canlı düşmesi, esnek puan düşümü ve `<= 50` Okuyucu Modu kısıtı.

4. **eFootball Turnuvası:**
   - [ ] Başvuru (`trust_score > 50` & tekil `gamerTag`) ve kayıt açıkken iptal etme.
   - [ ] 1. Tur (`D+1`), sonraki tur (`00:00` sonrası aynı gün), zorunlu SS'li itiraz çözümü ve "Önceki Turnuva Kazananları" arşivi.
```

## İlgili Referanslar
- `Screens/AdminShell.md`
- `Screens/StudentShell.md`
- `Modules/Efootball/base.md`
