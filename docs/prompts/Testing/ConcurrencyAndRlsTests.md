# PDD Test Promptu — `ConcurrencyAndRlsTests.md` (Yarış Durumu, RLS ve Güven Skoru Testleri)

## Amaç
Veritabanı kilitlerinin, rol izolasyonunun ve güven skoru (`<= 50`) kısıtlamalarının yüksek yük ve kötüye kullanım senaryolarında kırılmadığını doğrulamak.

## PDD Promptu
```text
Aşağıdaki güvenlik ve eşzamanlılık test senaryolarını doğrula:

1. **Eşzamanlılık (Concurrency) Testleri:**
   - Aynı boş çamaşır makinesine eşzamanlı iki `start_laundry` isteği gönderildiğinde yalnızca 1'i başarılı olmalı, diğeri hata almalıdır.
   - Aynı eFootball `gamer_tag` ile ikinci bir hesap turnuvaya başvurmaya çalıştığında veritabanı `UNIQUE` kısıtı işlemi reddetmelidir.
   - İtirazlı maç varken Admin `Sonraki Turu Başlat` aksiyonunu çağırdığında RPC işlemi engellemelidir.

2. **RLS ve Rol İzolasyonu Testleri:**
   - Öğrenci hesabı başka bir yurdun çamaşır makinesini başlatamamalı ve `my_dorm` kapsamlı forum/mezat içeriğini görememelidir.
   - Öğrenci kendi `trust_score` veya `role` sütununu doğrudan `UPDATE` ile değiştirememelidir.
   - Öğrenci, Admin hesabını `blocked_users` listesine ekleyememelidir.

3. **Güven Skoru (`<= 50`) Okuyucu Modu Testleri:**
   - `trust_score <= 50` olan öğrenci yemek yorumu, forum konusu/yanıtı, mezat ilanı, mekan önerisi ve eFootball turnuva başvurusu yapamamalı; yalnızca okuma yapabilmeli ve kısıtlanma sebebini görebilmelidir.
   - Admin hatalı verdiği puan cezasını geri aldığında ve skor `> 50` olduğunda öğrenci yetkileri geri açılmalıdır.
```

## İlgili Referanslar
- `Database/RlsPolicies.md`
- `Database/RpcAndConcurrency.md`
- `Rules/TrustScoreRules.md`
