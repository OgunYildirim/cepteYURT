# Modules / Admin / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Admin modülü için yetkilendirme ve RLS kurallarını uygula:
1. **Yalnızca Admin Erişimi:** `AuthGate` yalnızca `UserRole.admin` için `AdminShell` açar; uygulamada başka yönetim rolü yoktur.
2. **Backend RLS (`is_admin()`):** Tüm yönetici yazma/silme işlemleri (`dormitories`, `announcements`, `meals`, `notifications`, `trust_score_logs`, `resolve_dorm_change_request`, `reports` çözümü) Supabase tarafında `is_admin()` fonksiyonu ile doğrulanır; öğrenci tokenı ile çağrılamaz.
3. **Admin Koruması:** Öğrenciler Admin kullanıcılarını veya Admin'in eklediği sponsorlu (`Reklam`) mekanları engelleyemez.
```
