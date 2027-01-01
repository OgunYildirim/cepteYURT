# PDD Veritabanı Promptu — `RpcAndConcurrency.md` (Atomik Kilitler, RPC'ler ve `pg_cron`)

## Amaç
Yüksek eşzamanlı işlemlerde (çamaşır makinesi başlatma, eFootball turnuva katılımı, skor oylama, itiraz ve tur geçişi) yarış durumlarını (race condition) sunucu tarafında atomik RPC ve satır kilidi (`FOR UPDATE`) ile önlemek.

## PDD Promptu
```text
Tüm kritik yazma ve durum geçişi işlemlerini istemci yerine PostgreSQL RPC fonksiyonlarıyla atomik olarak gerçekleştir:

1. **Çamaşırhane Atomik Başlatma (`start_laundry` / `finish_laundry`):**
   - `laundry_machines` satırını `SELECT ... FOR UPDATE` ile kilitle.
   - Makine `musait` değilse veya öğrencinin zaten aktif bir yıkaması varsa (`laundry_max_per_user = 1`) hata döndür.
   - Süresi dolmuş makineleri `pg_cron` (`laundry_tick`) ile otomatik sıfırla.

2. **eFootball Turnuva & Maç Atomik RPC'leri:**
   - `join_efootball_tournament(tournament_id, gamer_tag)`: `trust_score > 50` kontrolü yap, kontenjanı `FOR UPDATE` ile kontrol et, tekil `gamer_tag` ile kaydet; kontenjan dolarsa 1. Tur tarihini otomatik `D + 1` olarak başlat.
   - `leave_efootball_tournament(tournament_id)`: Yalnızca kayıt açıkken başvuruyu iptal etmeye izin ver.
   - `propose_match_time`, `submit_room_code`, `cast_match_vote`, `open_match_dispute`: İyimser kilit (`version` veya durum kontrolü) ve satır kilidi ile eşzamanlı çakışmaları engelle.
   - Zıt oy veya itirazda `evidence_url` (SS) zorunluluğunu sunucuda doğrula.

3. **Admin Tur ve Güven Skoru RPC'leri:**
   - `admin_start_next_round(tournament_id)`: İtirazlı/bitmemiş maç varsa işlemi reddet; tümü bittiyse sonraki turu aynı gün (veya `00:00` öncesi için seçili tarih) olarak başlat.
   - `admin_apply_trust_decision(report_id, target_user_id, delta, reason)`: Esnek puan düşümü uygula, `trust_score` 50 ve altına düştüğünde kısıtlama bilgisini kaydet, hatalı kararın geri alınabilmesi için işlem geçmişi (audit log) tut.
```

## İlgili Referanslar
- `Rules/PerformanceAndConcurrencyRules.md`
- `Modules/Efootball/base.md`
- `Modules/Laundry/base.md`
