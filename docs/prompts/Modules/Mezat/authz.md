# Modules / Mezat / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Mezat modülü için yetkilendirme ve gizlilik kurallarını uygula:
1. **Telefon Gizliliği:** İlanlarda telefon numarası istenmez ve herkese açık gösterilmez; iletişim yalnızca uygulama içi `start_mezat_chat` sohbeti üzerinden kurulur.
2. **3 Seviyeli Kapsam (`0021`):** `mezat_items` tablosunda `can_view_dorm_scope` RLS politikası geçerlidir; kullanıcılar yalnızca kendi kapsamlarına uygun ilanları görür.
3. **Güven Skoru & Şikayet:** İlan açmak için `trust_score > 50` gerekir; uygunsuz ilanlar `reportDialog(..., 'mezat_item', ...)` ile şikayet edilir ve Admin paneline düşer.
```
