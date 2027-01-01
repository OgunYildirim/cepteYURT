# Modules / Meals / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Yemekhane modülü için yetkilendirme kurallarını uygula:
1. **Yurt Bazlı Menü & Yorum:** Öğrenci kendi kayıtlı yurdunun menüsünü ve o yurttaki günlük yorumları görür; gelecek tarihlere oy veremez.
2. **Güven Skoru & Şikayet:** Yorum eklemek için `trust_score > 50` gerekir (`guardTrustAction`). Başkasının yorumu `reportDialog(..., 'meal_comment', ...)` ile şikayet edilebilir; kullanıcı kendi yorumunu silebilir.
3. **Yönetim:** Menü ekleme/güncelleme yalnızca `is_admin()` yetkisiyle Admin panelinden yapılır.
```
