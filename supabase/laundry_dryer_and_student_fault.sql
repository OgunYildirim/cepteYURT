-- =====================================================================
-- cepteYURT: Çamaşır + Kurutma Makinesi Ayrımı & Öğrenci Arıza Bildirimi
-- =====================================================================

alter table public.dormitories
  add column if not exists dryer_machine_count smallint not null default 8
  check (dryer_machine_count between 0 and 60);

alter table public.laundry_machines
  add column if not exists machine_kind text not null default 'camasir'
  check (machine_kind in ('camasir', 'kurutma'));

alter table public.laundry_machines
  drop constraint if exists laundry_machines_dormitory_id_number_key;

alter table public.laundry_machines
  add constraint laundry_machines_dorm_kind_number_key unique (dormitory_id, machine_kind, number);

create or replace function public.sync_laundry_machines() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into laundry_machines (dormitory_id, machine_kind, number)
  select new.id, 'camasir', g from generate_series(1, new.laundry_machine_count) g
  on conflict (dormitory_id, machine_kind, number) do nothing;
  delete from laundry_machines
   where dormitory_id = new.id and machine_kind = 'camasir' and number > new.laundry_machine_count;

  insert into laundry_machines (dormitory_id, machine_kind, number)
  select new.id, 'kurutma', g from generate_series(1, new.dryer_machine_count) g
  on conflict (dormitory_id, machine_kind, number) do nothing;
  delete from laundry_machines
   where dormitory_id = new.id and machine_kind = 'kurutma' and number > new.dryer_machine_count;
  return new;
end $$;

drop trigger if exists trg_sync_laundry_machines on public.dormitories;
create trigger trg_sync_laundry_machines
  after insert or update of laundry_machine_count, dryer_machine_count on public.dormitories
  for each row execute function public.sync_laundry_machines();

-- Öğrencilerin kısıt olmadan makineyi arızalı yapması / arızayı kaldırması
create or replace function public.student_set_machine_status(p_machine uuid, p_status machine_status)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_status = 'dolu' then
    raise exception 'Yalnızca Boş veya Arızalı durumuna alınabilir.';
  end if;
  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  update laundry_machines set status = p_status, ends_at = null, updated_at = now() where id = p_machine;
end $$;

grant execute on function public.student_set_machine_status(uuid, machine_status) to authenticated;
