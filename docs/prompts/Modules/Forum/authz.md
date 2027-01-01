# Modules / Forum / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Toplu Forum modülü için yetkilendirme ve moderasyon kurallarını uygula:
1. **Kapsam & Cinsiyet İzolasyonu:** `can_view_dorm_scope` RLS politikası ile `female_dorms` konularını yalnızca kız yurdu öğrencileri, `male_dorms` konularını yalnızca erkek yurdu öğrencileri, `dorm` konularını yalnızca o yurdun öğrencileri görür.
2. **Güven Skoru (`> 50`):** Konu açma, yorum yapma ve beğenme/yanıtlama işlemleri `guardTrustAction` kontrolünden geçer.
3. **Yorum & Konu Şikayeti:** Başkasının konusu (`forum_topic`) veya yorum/yanıtı (`forum_comment`) `reportDialog` (SS + asılsız şikayet uyarısı) ile şikayet edilebilir; 3 şikayette otomatik gizlenir ve Admin `Gelen Talepler -> Şikayet` sekmesine iki taraflı düşer.
```
