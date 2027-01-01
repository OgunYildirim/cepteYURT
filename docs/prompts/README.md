# cepteYURT — PDD Paket Yapısı (`docs/prompts/`)



| Paket | İçerik |
| --- | --- |
| `Security/` | Kimlik doğrulama (`Authentication.md`) ve rol/RLS yetkilendirme (`Authorization.md`) |
| `Database/` | PostgreSQL şeması (`Schema.md`), RLS (`RlsPolicies.md`), atomik RPC/kilit (`RpcAndConcurrency.md`) ve seed verisi (`SeedAndCleanData.md`) |
| `Integrations/` | MOTAŞ HTTP API, FCM Push & Edge Functions, GPS/Harita ve Realtime/Storage |
| `DesignSystem/` | Aura açık/koyu renk paleti, kontrast kuralları ve ortak UI bileşenleri |
| `Modules/<Modül>/` | Her modül için `base.md` (iş mantığı/akış) ve `authz.md` (erişim/güvenlik kuralları) |
| `Screens/` | Tüm ana ekranlar için detaylı UI, durum ve etkileşim promptları |
| `Rules/` | Güven skoru, yurt/GSB, moderasyon/UGC ve performans/eşzamanlılık kuralları |
| `Testing/` | Eşzamanlılık/RLS testleri, widget akış testleri ve canlıya çıkış kontrol listesi |
| `01-analiz-ve-gereksinimler/` | Proje özeti, fonksiyonel/fonksiyonel olmayan gereksinimler, ekran haritası |
| `02-mimari-ve-veritabani/` | Teknik mimari, PostgreSQL şema tasarımı, kimlik doğrulama & RLS |
| `03-tasarim-ve-arayuz/` | Açık/koyu tema, Aura tasarım sistemi ve UI/UX kuralları |
| `05-ai-promptlari/` | Kurulumdan canlıya tüm modüllerin tekrarlanabilir AI prompt paketleri (`01`..`05`) |
| `00-BASLA-BURADAN.md` | Ana rehber, kriter tablosu ve izlenebilirlik matrisi |
| `00-kullanici-prompt-gunlugu.md` | Geliştiricinin süreç boyunca verdiği ham promptların kronolojik günlüğü |
