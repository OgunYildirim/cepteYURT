-- Kullanıcıya özel Güven Skoru (varsayılan 100, 0-100 arası).

alter table public.profiles
  add column if not exists trust_score integer not null default 100
  check (trust_score >= 0 and trust_score <= 100);
