# PDD Test Promptu — `WidgetAndFlowTests.md` (Widget ve Kullanıcı Akışı Testleri)

## Amaç
Arayüzdeki kritik kullanıcı hatalarının (kayıt formunun temizlenmemesi, çift buton görünmesi, bracket kaydırma sıçraması vb.) tekrar oluşmadığını otomatik widget testleriyle güvence altına almak.

## PDD Promptu
```text
Flutter widget ve akış testlerinde (`test/widget_test.dart` ve alt testler) şu senaryoları doğrula:

1. **Kayıt Ekranı Temizleme Testi:**
   - Kayıt başarılı olduğunda veya ekrandan çıkıldığında ad, e-posta ve şifre controller'larının tamamen sıfırlandığını doğrula.
   - Konum doğrulaması sonrası otomatik yurt atanmadığını, yurt seçiminin `_DormPickerSheet` üzerinden yapıldığını ve 11 yurdun listelendiğini doğrula.

2. **Meydan & Yemekhane UI Testleri:**
   - Mezat boş durumunda ekranda yalnızca 1 adet `İlan Ver` butonu bulunduğunu doğrula.
   - Forum yorum kartında `Yanıtları gör (N)` butonunun `Cevapla` butonunun sağında yer aldığını ve tıklandığında alt yanıtları açtığını doğrula.
   - Cinsiyet filtresi kapsül butonlarında sayı etiketi olmadığını doğrula.

3. **eFootball Bracket & Şikayet Testleri:**
   - Eşleşmeler ekranında en sola/en sağa kaydırmada atlama/ters yön sıçraması olmadığını doğrula.
   - eFootball zıt oy / itiraz dialogunda SS yüklenmeden gönderim butonunun engellendiğini doğrula.
```

## İlgili Referanslar
- `Screens/LoginScreen.md`
- `Screens/ForumScreen.md`
- `Screens/MezatScreen.md`
- `Screens/EfootballScreen.md`
