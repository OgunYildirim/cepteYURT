# Rules / PerformanceAndConcurrencyRules — Hız, Önbellek & Eşzamanlılık Kuralları

## Detaylı PDD Promptu
```text
cepteYURT Flutter uygulamasında 60/120 FPS akıcılık ve veri tutarlılığı için şu kuralları uygula:

1. **Açılış & Ön Yükleme:**
   - `main()` içinde ağır başlatmaları `Future.wait` ile paralelleştir; ilk frame'i bloklama.
   - `StudentShell` içinde MOTAŞ canlı GPS panelini gizli (`Offstage`) ön ısıtma ile giriş anında hazırla (`TransportPreloadService`), böylece Ulaşım sekmesi ilk karede hazır verilerle açılsın.

2. **Kademeli GPS & Canlı HTTP (`MotasDirectApi`):**
   - Önce `getLastKnownPosition` ile anında sonuç göster, ardından arka planda `LocationAccuracy.high` (15 sn zaman aşımı / 50 m filtre) ile güncelle.
   - MOTAŞ canlı verisini doğrudan HTTP (~300 ms) ve 15 sn arka plan poller ile çek; refresh bekleme süresini 3 sn ile sınırla ve geçici hatalarda mevcut canlı veriyi (`preserveLive`) koru.

3. **Liste, Arama & Görsel Optimizasyonu:**
   - Arama alanlarında `280 ms` debounce kullan; yoğun listelerde `ListView.builder` / `ListView.separated` ve görsellerde bellek dostu boyutlandırma (`cacheWidth`) uygula.
   - Yükleme anlarında düz spinner yerine iskelet/shimmer (`_AuraSkeletonLoading`) kullan.

4. **Sunucu Tarafı Eşzamanlılık (Concurrency):**
   - Çamaşır makinesi başlatma (`start_laundry_machine`) ve eFootball turnuva güncellemeleri (`save_efootball_tournament_atomic` — `FOR UPDATE` + `version` iyimser kilidi) atomik RPC ile çalışır; çakışmalarda veri ezilmez.
```
