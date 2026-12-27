-- =====================================================================
-- 0018: Şikayet / Raporlara İsteğe Bağlı Ekran Görüntüsü (SS) Desteği
-- =====================================================================

alter table public.reports
  add column if not exists screenshot_url text;
