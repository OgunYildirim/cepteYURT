# Modules / Laundry / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Çamaşırhane modülü için yetkilendirme kurallarını uygula:
1. **Yurt İzolasyonu:** Öğrenci yalnızca kendi kayıtlı yurdunun (`dormitory_id`) makinelerini görür ve başlatabilir.
2. **Sahiplik:** Başlatılan makineyi yalnızca başlatan öğrenci (veya Admin) durdurabilir/iptal edebilir; başka öğrencinin aktif yıkamasını bozamaz.
3. **Admin Yetkisi:** Makine sayısı ve `arızalı` durumu yalnızca `is_admin()` tarafından değiştirilebilir.
```
