# Modules / Places / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Mekanlar modülü için yetkilendirme ve moderasyon kurallarını uygula:
1. **İsimsiz Öneri & Şikayet:** Kartta öneren ismi görünmez ancak `Place.createdBy` veritabanında saklanır. Sponsorlu/Admin mekanları hariç her mekan kartında `Öneriyi şikayet et` butonu yer alır.
2. **Admin Tarafında İki Taraflı Görünüm:** Bir mekan şikayet edildiğinde `moderationReports()` `places.created_by` üzerinden şikayet edilen kullanıcıyı çözer; Admin panelinde hem **Şikayet Eden** hem **Şikayet Edilen** görünür.
3. **Güven Skoru & Sponsorluk:** Mekan önerisi eklemek için `trust_score > 50` gerekir; `Reklam` rozetli sponsorlu mekanları yalnızca `is_admin()` ekleyebilir.
```
