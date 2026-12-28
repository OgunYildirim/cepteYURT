-- =====================================================================
-- 0020: Yurt Memuru (staff) Rolü & staff_invites Temizliği (Yalnızca Admin + Öğrenci)
-- =====================================================================

-- 1. Varsa eski 'staff' profillerini 'student' rolüne çek
update public.profiles
set role = 'student'
where role::text = 'staff';

-- 2. Kullanılmayan staff_invites tablosunu kaldır
drop table if exists public.staff_invites cascade;

-- 3. is_staff() helper'ını yalnızca admin döndürecek şekilde sadeleştir
create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_admin();
$$;
