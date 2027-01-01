# Modules / Transport / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Ulaşım modülü için izin ve erişim kurallarını uygula:
1. **Konum İzni:** Yalnızca standart konum izni (`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`) kullanılır; `NEARBY_WIFI_DEVICES` izni kesinlikle istenmez.
2. **Gizlilik & Fallback:** Konum kapalıysa veya izin verilmediyse uygulama kilitlenmez; varsayılan yurt/Malatya merkez koordinatına düşer ve manuel durak seçimine izin verir.
3. **Erişim:** Giriş yapmış tüm aktif öğrenciler ulaşım saatlerini ve canlı haritayı görüntüleyebilir.
```
