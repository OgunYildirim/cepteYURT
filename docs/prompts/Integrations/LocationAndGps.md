# PDD Entegrasyon Promptu — `LocationAndGps.md` (Malatya Konum Doğrulama ve Yüksek DPI Harita)

## Amaç
Kayıt sırasında kullanıcının Malatya il sınırları içinde olduğunu GPS ile doğrulamak ve Ulaşım modülünde yolun hangi tarafındaki durağın seçili olduğunu net gösteren yüksek çözünürlüklü harita sunmak.

## PDD Promptu
```text
Konum ve Harita entegrasyonunu aşağıdaki kurallarla uygula:

1. **Kayıt Sırasında Malatya Konum Doğrulama:**
   - GPS ile alınan koordinatın Malatya il sınırları içinde olup olmadığı kontrol edilir.
   - Doğrulama başarılı olduğunda kullanıcıya otomatik yurt atanmaz; yalnızca Malatya doğrulaması onaylanır ve kullanıcı yurdunu temalı seçim penceresinden kendisi seçer.
   - Profil düzenleme ekranında konum doğrulama adımı bulunmaz.

2. **Taze GPS Politikası (Ulaşım):**
   - `15 saniye / 50 metre` hassasiyetle taze konum alınarak en yakın durak hesaplanır.

3. **Sade ve Net Ulaşım Haritası (`flutter_map`):**
   - Harita `retinaMode: true` ve `maxZoom: 19.0` (varsayılan net odak `16.5`) ile yapılandırılır.
   - Gereksiz ekstra rota çizgileri ve üst üste binen rozetler olmadan sade görünüm korunur; kullanıcı yakınlaştırdığında durağın yolun gidiş mi dönüş mü tarafında olduğunu sokak netliğinde ayırt edebilir.
```

## İlgili Referanslar
- `Screens/LoginScreen.md`
- `Screens/TransportScreen.md`
- `Security/Authentication.md`
