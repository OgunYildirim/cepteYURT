-- =====================================================================
-- 0002: Yardımcı fonksiyonlar, tetikleyiciler, RPC'ler ve görünümler
-- =====================================================================

-- ---------------------------------------------------------------------
-- Yardımcı fonksiyonlar (RLS politikalarında kullanılır)
-- ---------------------------------------------------------------------
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'admin' and not is_blocked from profiles where id = auth.uid()), false)
$$;

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'staff' and not is_blocked from profiles where id = auth.uid()), false)
$$;

create or replace function public.is_active_student() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select role = 'student' and not is_blocked and dormitory_id is not null
                   from profiles where id = auth.uid()), false)
$$;

create or replace function public.my_dorm() returns uuid
language sql stable security definer set search_path = public as $$
  select dormitory_id from profiles where id = auth.uid()
$$;

create or replace function public.my_block() returns uuid
language sql stable security definer set search_path = public as $$
  select block_id from profiles where id = auth.uid()
$$;

create or replace function public.dorm_type_of(p_dorm uuid) returns dorm_gender
language sql stable security definer set search_path = public as $$
  select dorm_type from dormitories where id = p_dorm
$$;

create or replace function public.my_dorm_type() returns dorm_gender
language sql stable security definer set search_path = public as $$
  select dorm_type_of(my_dorm())
$$;

create or replace function public.dorms_all_of_type(p_dorms uuid[], p_type dorm_gender) returns boolean
language sql stable security definer set search_path = public as $$
  select cardinality(p_dorms) > 0 and not exists (
    select 1 from unnest(p_dorms) d where dorm_type_of(d) is distinct from p_type)
$$;

create or replace function public.is_conversation_member(p_conv uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from conversation_members where conversation_id = p_conv and user_id = auth.uid())
$$;

-- Doğrulanmış, engellenmemiş, yurdu seçilmiş öğrenci değilse hata fırlatır.
create or replace function public.require_student() returns uuid
language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null or not exists (
    select 1 from profiles
    where id = uid and role = 'student' and not is_blocked and dormitory_id is not null) then
    raise exception 'Bu işlem için doğrulanmış bir öğrenci hesabı gerekir.';
  end if;
  return uid;
end $$;

create or replace function public.require_staff_of(p_dorm uuid) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null or not (
       is_admin()
    or (is_staff() and my_dorm() = p_dorm)) then
    raise exception 'Bu işlem için yetkiniz yok.';
  end if;
  return uid;
end $$;

-- ---------------------------------------------------------------------
-- Bildirim üretimi (yalnızca sunucu tarafı; istemciye kapalı)
-- ---------------------------------------------------------------------
create or replace function public.notify(
  p_user uuid, p_type text, p_title text, p_body text default null, p_data jsonb default '{}'::jsonb)
returns void language plpgsql security definer set search_path = public as $$
declare pref text; enabled boolean;
begin
  pref := case p_type
    when 'announcement' then 'announcements'
    when 'ticket'       then 'tickets'
    when 'swap'         then 'swaps'
    when 'meal'         then 'meal_reminder'
    else null end;
  if pref is not null then
    select coalesce((notification_prefs ->> pref)::boolean, true) into enabled
    from profiles where id = p_user;
    if not coalesce(enabled, true) then return; end if;
  end if;
  insert into notifications (user_id, type, title, body, data) values (p_user, p_type, p_title, p_body, p_data);
end $$;
revoke execute on function public.notify(uuid, text, text, text, jsonb) from public, anon, authenticated;

create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$
begin new.updated_at := now(); return new; end $$;

-- ---------------------------------------------------------------------
-- Personel / yönetici kullanıcı adı → e-posta çözümleme (giriş öncesi)
-- NOT: Canlı ortamda kullanıcı adı taramasını önlemek için hız sınırlamalı
-- bir Supabase Edge Function arkasından çağrılmalıdır.
-- ---------------------------------------------------------------------
create or replace function public.resolve_staff_email(p_identifier text) returns text
language plpgsql stable security definer set search_path = public as $$
declare
  v_id text := lower(trim(coalesce(p_identifier, '')));
  v_email text;
begin
  if v_id = '' then return null; end if;
  if position('@' in v_id) > 0 then
    return v_id;
  end if;
  select p.email into v_email
  from profiles p
  where lower(p.username) = v_id
    and p.role in ('staff', 'admin')
    and not p.is_blocked
  limit 1;
  if v_email is not null then return v_email; end if;
  select s.email into v_email
  from staff_invites s
  where lower(s.username) = v_id
  limit 1;
  return v_email;
end $$;
grant execute on function public.resolve_staff_email(text) to anon, authenticated;

-- ---------------------------------------------------------------------
-- Kayıt (v2): öğrenci için GSB Wi-Fi + Malatya konumu yeterli; .edu.tr opsiyonel rozet.
-- Davetli personel için istisna (harici ağ / konum kontrolü yok).
-- NOT: İstemci SSID ve konum doğrulaması tek başına taklit edilebilir. Canlı ortamda
-- ilk kayıt isteğini Supabase Edge Function üzerinden geçirerek istemcinin
-- çıkış IP'sini `gsb_network_rules.allowed_cidrs` ile sunucuda doğrulayın.
-- ---------------------------------------------------------------------
create or replace function public.enforce_signup_domain() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_enforce_gsb boolean := true;
begin
  if exists (select 1 from staff_invites where lower(email) = lower(new.email)) then
    return new;
  end if;
  select coalesce((value)::boolean, true) into v_enforce_gsb
  from app_settings where key = 'gsb_enforce_registration';
  if v_enforce_gsb then
    if not coalesce((new.raw_user_meta_data ->> 'registered_via_gsb')::boolean, false) then
      raise exception 'İlk öğrenci kaydı yalnızca GSB Wi-Fi ağına bağlıyken yapılabilir.';
    end if;
    if not coalesce((new.raw_user_meta_data ->> 'registered_in_malatya')::boolean, false) then
      raise exception 'İlk öğrenci kaydı yalnızca Malatya sınırları içerisindeyken yapılabilir.';
    end if;
  end if;
  return new;
end $$;

create trigger trg_enforce_signup_domain
  before insert on auth.users
  for each row execute function public.enforce_signup_domain();

create or replace function public.resolve_dorm_from_portal_name(p_raw text) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare
  v_norm text := lower(coalesce(p_raw, ''));
  v_id uuid;
begin
  v_norm := translate(v_norm, 'İIıĞğÜüŞşÖöÇç', 'iiigguussoocc');
  v_norm := trim(regexp_replace(v_norm, '[^a-z0-9]+', ' ', 'g'));
  if v_norm = '' then return null; end if;

  if v_norm like '%esref bitlis%' then
    select id into v_id from dormitories where name ilike '%Eşref Bitlis%' limit 1;
  elsif v_norm like '%ilhan akinci%' then
    select id into v_id from dormitories where name ilike '%İlhan Akıncı%' limit 1;
  elsif v_norm like '%malatya kiz%' then
    select id into v_id from dormitories where name ilike '%Malatya Kız%' limit 1;
  elsif v_norm like '%gozde%' then
    select id into v_id from dormitories where name ilike '%Gözde%' limit 1;
  elsif v_norm like '%battalgazi erkek%' or v_norm like '%battalgazi ogrenci%' or v_norm like '%battalgazi yurdu%' then
    select id into v_id from dormitories where name ilike '%Battalgazi%' limit 1;
  elsif v_norm like '%beydagi a%' then
    select id into v_id from dormitories where name ilike '%Beydağı A%' limit 1;
  elsif v_norm like '%beydagi b%' then
    select id into v_id from dormitories where name ilike '%Beydağı B%' limit 1;
  end if;
  return v_id;
end $$;
revoke execute on function public.resolve_dorm_from_portal_name(text) from public, anon, authenticated;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  inv staff_invites;
  v_is_edu boolean := lower(new.email) like '%.edu.tr';
  v_dorm_id uuid;
begin
  select * into inv from staff_invites where lower(email) = lower(new.email);
  if found then
    insert into profiles (id, email, username, role, dormitory_id, full_name, is_verified, is_edu_verified)
    values (new.id, new.email, nullif(lower(trim(inv.username)), ''), inv.role, inv.dormitory_id, inv.full_name, true, v_is_edu);
  else
    v_dorm_id := resolve_dorm_from_portal_name(new.raw_user_meta_data ->> 'detected_dorm_name');
    insert into profiles (
      id, email, role, full_name, dormitory_id, is_verified,
      edu_email, is_edu_verified,
      registered_via_gsb, registered_in_malatya,
      registered_wifi_ssid, registered_lat, registered_lng, registered_ip
    )
    values (
      new.id,
      new.email,
      'student',
      nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
      v_dorm_id,
      (new.email_confirmed_at is not null),
      case when v_is_edu then lower(new.email) else null end,
      v_is_edu and (new.email_confirmed_at is not null),
      coalesce((new.raw_user_meta_data ->> 'registered_via_gsb')::boolean, false),
      coalesce((new.raw_user_meta_data ->> 'registered_in_malatya')::boolean, false),
      nullif(trim(new.raw_user_meta_data ->> 'registered_wifi_ssid'), ''),
      nullif(new.raw_user_meta_data ->> 'registered_lat', '')::double precision,
      nullif(new.raw_user_meta_data ->> 'registered_lng', '')::double precision,
      nullif(trim(new.raw_user_meta_data ->> 'registered_ip'), '')
    );
  end if;
  return new;
end $$;

create trigger trg_handle_new_user
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Öğrenci e-posta OTP onaylandığında `is_verified` (ve .edu.tr ise `is_edu_verified`) alanını aç
create or replace function public.sync_email_verified() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.email_confirmed_at is not null and old.email_confirmed_at is null then
    update profiles
    set is_verified = true,
        is_edu_verified = case when lower(new.email) like '%.edu.tr' then true else is_edu_verified end,
        edu_email = case when lower(new.email) like '%.edu.tr' then lower(new.email) else edu_email end
    where id = new.id;
  end if;
  return new;
end $$;

create trigger trg_sync_email_verified
  after update of email_confirmed_at on auth.users
  for each row execute function public.sync_email_verified();

-- Kullanıcılar rol / engel / doğrulama / GSB & Malatya kayıt kanıtı / kullanıcı adı alanlarını değiştiremez
create or replace function public.protect_profile_columns() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.updated_at := now();
  if auth.uid() is not null and not is_admin() then
    new.role := old.role;
    new.is_blocked := old.is_blocked;
    new.is_verified := old.is_verified;
    new.edu_email := old.edu_email;
    new.is_edu_verified := old.is_edu_verified;
    new.email := old.email;
    new.username := old.username;
    new.registered_via_gsb := old.registered_via_gsb;
    new.registered_in_malatya := old.registered_in_malatya;
    new.registered_wifi_ssid := old.registered_wifi_ssid;
    new.registered_lat := old.registered_lat;
    new.registered_lng := old.registered_lng;
    new.registered_ip := old.registered_ip;
    if old.role = 'staff' or (old.role = 'student' and old.registered_via_gsb and old.dormitory_id is not null) then
      new.dormitory_id := old.dormitory_id;
    end if;
  end if;
  -- blok, seçilen yurda ait olmalı
  if new.block_id is not null and not exists (
      select 1 from dorm_blocks where id = new.block_id and dormitory_id = new.dormitory_id) then
    new.block_id := null;
  end if;
  return new;
end $$;

create trigger trg_protect_profile_columns
  before update on public.profiles
  for each row execute function public.protect_profile_columns();

-- İsteğe bağlı .edu.tr doğrulaması: şahsi giriş e-postasını değiştirmeden
-- Supabase Auth üzerinden OTP ile doğrulanmış .edu.tr adresini profile işler.
create or replace function public.verify_student_edu_email(p_edu_email text) returns void
language plpgsql security definer set search_path = public, auth as $$
declare
  v_uid uuid := auth.uid();
  v_edu text := lower(trim(coalesce(p_edu_email, '')));
begin
  if v_uid is null then
    raise exception 'Oturum gerekli.';
  end if;
  if v_edu not like '%.edu.tr' then
    raise exception 'Geçerli bir .edu.tr adresi girin.';
  end if;
  if not exists (
    select 1 from auth.users
    where lower(email) = v_edu and email_confirmed_at is not null
  ) then
    raise exception 'E-posta doğrulaması henüz tamamlanmadı.';
  end if;
  if exists (
    select 1 from public.profiles
    where lower(edu_email) = v_edu and id <> v_uid
  ) then
    raise exception 'Bu .edu.tr adresi başka bir hesapta doğrulanmış.';
  end if;

  update public.profiles
  set edu_email = v_edu,
      is_edu_verified = true
  where id = v_uid;
end $$;

grant execute on function public.verify_student_edu_email(text) to authenticated;

-- Genel updated_at tetikleyicileri
create trigger trg_announcements_touch before update on public.announcements
  for each row execute function public.touch_updated_at();
create trigger trg_tickets_touch before update on public.tickets
  for each row execute function public.touch_updated_at();
create trigger trg_canteen_touch before update on public.canteen_items
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------
-- Çamaşır makinelerini yurt kapasitesine göre senkronize et
-- ---------------------------------------------------------------------
create or replace function public.sync_laundry_machines() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into laundry_machines (dormitory_id, number)
  select new.id, g from generate_series(1, new.laundry_machine_count) g
  on conflict (dormitory_id, number) do nothing;
  delete from laundry_machines where dormitory_id = new.id and number > new.laundry_machine_count;
  return new;
end $$;

create trigger trg_sync_laundry_machines
  after insert or update of laundry_machine_count on public.dormitories
  for each row execute function public.sync_laundry_machines();

-- ---------------------------------------------------------------------
-- Duyuru yayınlanınca ilgili öğrencilere bildirim
-- ---------------------------------------------------------------------
create or replace function public.on_announcement_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  for r in
    select id from profiles
    where role = 'student' and not is_blocked and dormitory_id = new.dormitory_id
      and (cardinality(new.target_block_ids) = 0 or block_id = any (new.target_block_ids))
  loop
    perform notify(r.id, 'announcement',
      case when new.is_urgent then '🚨 ' || new.title else new.title end,
      left(new.body, 140), jsonb_build_object('announcement_id', new.id));
  end loop;
  return new;
end $$;

create trigger trg_announcement_created
  after insert on public.announcements
  for each row execute function public.on_announcement_created();

-- ---------------------------------------------------------------------
-- Bilet: ilk olay + personel bildirimi
-- ---------------------------------------------------------------------
create or replace function public.on_ticket_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  insert into ticket_events (ticket_id, author_id, author_is_staff, status, message)
  values (new.id, new.user_id, false, 'iletildi', 'Talebiniz iletildi.');
  for r in select id from profiles where role = 'staff' and dormitory_id = new.dormitory_id loop
    perform notify(r.id, 'staff_ticket',
      case new.kind when 'ariza' then 'Yeni arıza talebi' else 'Yeni şikayet / öneri' end,
      new.category, jsonb_build_object('ticket_id', new.id));
  end loop;
  return new;
end $$;

create trigger trg_ticket_created
  after insert on public.tickets
  for each row execute function public.on_ticket_created();

-- Personelin biletleri yanıtlaması / durum güncellemesi
create or replace function public.staff_respond_ticket(
  p_ticket uuid, p_status ticket_status, p_message text default null)
returns void language plpgsql security definer set search_path = public as $$
declare t tickets;
begin
  select * into t from tickets where id = p_ticket;
  if not found then raise exception 'Talep bulunamadı.'; end if;
  perform require_staff_of(t.dormitory_id);
  update tickets set status = p_status where id = p_ticket;
  insert into ticket_events (ticket_id, author_id, author_is_staff, status, message)
  values (p_ticket, auth.uid(), true, p_status, nullif(trim(coalesce(p_message, '')), ''));
  perform notify(t.user_id, 'ticket', 'Talebiniz güncellendi',
    coalesce(nullif(trim(coalesce(p_message, '')), ''), 'Durum: ' || p_status::text),
    jsonb_build_object('ticket_id', p_ticket));
end $$;

-- ---------------------------------------------------------------------
-- Çamaşırhane RPC'leri
-- ---------------------------------------------------------------------
create or replace function public.start_laundry(p_machine uuid, p_minutes integer)
returns void language plpgsql security definer set search_path = public as $$
declare
  uid uuid := require_student();
  m laundry_machines;
  max_per_user integer;
  grace integer;
  active_count integer;
begin
  if p_minutes is null or p_minutes < 10 or p_minutes > 240 then
    raise exception 'Süre 10 dakika ile 4 saat arasında olmalıdır.';
  end if;
  select coalesce((value #>> '{}')::int, 1) into max_per_user from app_settings where key = 'laundry_max_per_user';
  select coalesce((value #>> '{}')::int, 10) into grace from app_settings where key = 'laundry_grace_minutes';
  max_per_user := coalesce(max_per_user, 1);
  grace := coalesce(grace, 10);

  select * into m from laundry_machines where id = p_machine for update;
  if not found or m.dormitory_id <> my_dorm() then raise exception 'Makine bulunamadı.'; end if;
  if m.status = 'arizali' then raise exception 'Bu makine arızalı.'; end if;
  if m.status = 'dolu' and m.ends_at + make_interval(mins => grace) > now() then
    raise exception 'Bu makine şu an dolu.';
  end if;

  select count(*) into active_count from laundry_sessions
  where user_id = uid and released_at is null and ends_at > now();
  if active_count >= max_per_user then
    raise exception 'Aynı anda en fazla % makineyi kullanabilirsiniz.', max_per_user;
  end if;

  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  insert into laundry_sessions (machine_id, user_id, ends_at)
  values (p_machine, uid, now() + make_interval(mins => p_minutes));
  update laundry_machines
     set status = 'dolu', ends_at = now() + make_interval(mins => p_minutes), updated_at = now()
   where id = p_machine;
end $$;

create or replace function public.finish_laundry(p_machine uuid)
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student();
begin
  if not exists (select 1 from laundry_sessions
                 where machine_id = p_machine and user_id = uid and released_at is null) then
    raise exception 'Bu makineyi siz başlatmadınız.';
  end if;
  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  update laundry_machines set status = 'bos', ends_at = null, updated_at = now() where id = p_machine;
end $$;

create or replace function public.staff_set_machine_status(p_machine uuid, p_status machine_status)
returns void language plpgsql security definer set search_path = public as $$
declare m laundry_machines;
begin
  if p_status = 'dolu' then raise exception 'Personel makineyi yalnızca Boş veya Arızalı yapabilir.'; end if;
  select * into m from laundry_machines where id = p_machine;
  if not found then raise exception 'Makine bulunamadı.'; end if;
  perform require_staff_of(m.dormitory_id);
  update laundry_sessions set released_at = now() where machine_id = p_machine and released_at is null;
  update laundry_machines set status = p_status, ends_at = null, updated_at = now() where id = p_machine;
end $$;

-- Her dakika çalışır (pg_cron): biten makineler için bildirim + otomatik boşalt
create or replace function public.laundry_tick() returns void
language plpgsql security definer set search_path = public as $$
declare r record; grace integer;
begin
  select coalesce((value #>> '{}')::int, 10) into grace from app_settings where key = 'laundry_grace_minutes';
  grace := coalesce(grace, 10);
  for r in
    select s.id, s.user_id, mm.number, mm.id as machine_id
    from laundry_sessions s join laundry_machines mm on mm.id = s.machine_id
    where s.notified = false and s.released_at is null and s.ends_at <= now()
  loop
    perform notify(r.user_id, 'laundry', 'Çamaşırınız bitti',
      r.number || ' numaralı makine tamamlandı.', jsonb_build_object('machine_id', r.machine_id));
    update laundry_sessions set notified = true where id = r.id;
  end loop;

  update laundry_sessions set released_at = now()
   where released_at is null and ends_at + make_interval(mins => grace) < now();
  update laundry_machines
     set status = 'bos', ends_at = null, updated_at = now()
   where status = 'dolu' and ends_at + make_interval(mins => grace) < now();
end $$;

-- ---------------------------------------------------------------------
-- Becayiş: otomatik çapraz eşleşme, talep akışı, tamamlama
-- ---------------------------------------------------------------------
create or replace function public.ensure_pair_conversation(
  p_kind conversation_kind, p_ref uuid, p_a uuid, p_b uuid, p_title text)
returns uuid language plpgsql security definer set search_path = public as $$
declare cid uuid;
begin
  select c.id into cid from conversations c
  where c.kind = p_kind and c.ref_id = p_ref and not c.is_group
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = p_a)
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = p_b)
  limit 1;
  if cid is null then
    insert into conversations (kind, ref_id, title) values (p_kind, p_ref, p_title) returning id into cid;
    insert into conversation_members (conversation_id, user_id) values (cid, p_a), (cid, p_b);
  end if;
  return cid;
end $$;
revoke execute on function public.ensure_pair_conversation(conversation_kind, uuid, uuid, uuid, text)
  from public, anon, authenticated;

create or replace function public.ensure_group_conversation(
  p_ref uuid, p_owner uuid, p_member uuid, p_title text)
returns uuid language plpgsql security definer set search_path = public as $$
declare cid uuid;
begin
  select id into cid from conversations where kind = 'post' and ref_id = p_ref and is_group limit 1;
  if cid is null then
    insert into conversations (kind, ref_id, title, is_group) values ('post', p_ref, p_title, true) returning id into cid;
    insert into conversation_members (conversation_id, user_id) values (cid, p_owner);
  end if;
  insert into conversation_members (conversation_id, user_id) values (cid, p_member) on conflict do nothing;
  return cid;
end $$;
revoke execute on function public.ensure_group_conversation(uuid, uuid, uuid, text)
  from public, anon, authenticated;

create or replace function public.on_swap_listing_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare b record; n integer;
begin
  if new.status <> 'active' then return new; end if;
  for b in
    select * from swap_listings l
    where l.status = 'active' and l.expires_at > now() and l.user_id <> new.user_id
      and l.from_dorm_id = any (new.target_dorm_ids)
      and new.from_dorm_id = any (l.target_dorm_ids)
  loop
    insert into swap_matches (listing_a, listing_b)
    values (least(new.id, b.id), greatest(new.id, b.id)) on conflict do nothing;
    get diagnostics n = row_count;
    if n > 0 then
      perform notify(new.user_id, 'swap', 'Birebir becayiş eşleşmesi bulundu!',
        'Karşılıklı yer değişimi yapabileceğiniz bir ilan var.', jsonb_build_object('listing_id', b.id));
      perform notify(b.user_id, 'swap', 'Birebir becayiş eşleşmesi bulundu!',
        'Karşılıklı yer değişimi yapabileceğiniz bir ilan var.', jsonb_build_object('listing_id', new.id));
    end if;
  end loop;
  return new;
end $$;

create trigger trg_swap_listing_created
  after insert on public.swap_listings
  for each row execute function public.on_swap_listing_created();

create or replace function public.on_swap_request_created() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  select user_id into owner from swap_listings where id = new.listing_id;
  perform notify(owner, 'swap', 'Yeni becayiş talebi', 'İlanınıza bir becayiş talebi geldi.',
    jsonb_build_object('request_id', new.id, 'listing_id', new.listing_id));
  return new;
end $$;

create trigger trg_swap_request_created
  after insert on public.swap_requests
  for each row execute function public.on_swap_request_created();

create or replace function public.respond_swap_request(p_request uuid, p_accept boolean)
returns uuid language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); r swap_requests; l swap_listings; cid uuid;
begin
  select * into r from swap_requests where id = p_request for update;
  if not found then raise exception 'Talep bulunamadı.'; end if;
  select * into l from swap_listings where id = r.listing_id;
  if l.user_id <> uid then raise exception 'Bu talebi yanıtlama yetkiniz yok.'; end if;
  if r.status <> 'pending' then raise exception 'Talep zaten yanıtlanmış.'; end if;
  if p_accept then
    update swap_requests set status = 'accepted' where id = p_request;
    cid := ensure_pair_conversation('swap', l.id, uid, r.requester_id, 'Becayiş görüşmesi');
    perform notify(r.requester_id, 'swap', 'Becayiş talebiniz onaylandı',
      'Artık sohbet üzerinden iletişime geçebilirsiniz.', jsonb_build_object('conversation_id', cid));
    return cid;
  else
    update swap_requests set status = 'rejected' where id = p_request;
    perform notify(r.requester_id, 'swap', 'Becayiş talebiniz reddedildi', null, '{}'::jsonb);
    return null;
  end if;
end $$;

create or replace function public.complete_swap(p_request uuid)
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); r swap_requests; l swap_listings; other uuid;
begin
  select * into r from swap_requests where id = p_request for update;
  if not found then raise exception 'Talep bulunamadı.'; end if;
  select * into l from swap_listings where id = r.listing_id;
  if uid not in (l.user_id, r.requester_id) then raise exception 'Yetkiniz yok.'; end if;
  if r.status <> 'accepted' then raise exception 'Yalnızca onaylanmış talepler tamamlanabilir.'; end if;
  update swap_requests set status = 'completed' where id = p_request;
  update swap_listings set status = 'matched'
   where status = 'active' and user_id in (l.user_id, r.requester_id);
  other := case when uid = l.user_id then r.requester_id else l.user_id end;
  perform notify(other, 'swap', 'Becayiş tamamlandı', 'Karşı taraf eşleşmeyi tamamlandı olarak işaretledi.', '{}'::jsonb);
end $$;

-- ---------------------------------------------------------------------
-- Topluluk ilanları
-- ---------------------------------------------------------------------
create or replace function public.set_post_defaults() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.dormitory_id := my_dorm();
  new.user_id := auth.uid();
  if new.expires_at is null then
    new.expires_at := case new.kind
      when 'borrow' then now() + interval '24 hours'
      when 'game'   then coalesce(new.starts_at, now()) + interval '1 hour'
      when 'cargo'  then now() + interval '7 days'
      when 'ride'   then coalesce(new.starts_at, now() + interval '1 day') + interval '2 hours'
      else now() + interval '30 days' end;
  end if;
  return new;
end $$;

create trigger trg_set_post_defaults
  before insert on public.community_posts
  for each row execute function public.set_post_defaults();

create or replace function public.join_post(p_post uuid, p_message text default null)
returns text language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); p community_posts;
begin
  select * into p from community_posts where id = p_post for update;
  if not found or p.status <> 'open' or (p.expires_at is not null and p.expires_at < now()) then
    raise exception 'İlan artık aktif değil.';
  end if;
  if p.user_id = uid then raise exception 'Kendi ilanınıza katılamazsınız.'; end if;
  if p.kind in ('borrow', 'cargo', 'group_order') and p.dormitory_id <> my_dorm() then
    raise exception 'Bu ilan yalnızca aynı yurttaki öğrencilere açıktır.';
  end if;
  if exists (select 1 from post_responses where post_id = p_post and user_id = uid) then
    raise exception 'Bu ilana zaten talepte bulundunuz.';
  end if;

  if p.kind in ('game', 'ride', 'group_order') then
    if p.capacity is not null and p.joined_count >= p.capacity then raise exception 'Kontenjan dolu.'; end if;
    insert into post_responses (post_id, user_id, status, message) values (p_post, uid, 'accepted', p_message);
    update community_posts
       set joined_count = joined_count + 1,
           status = case when capacity is not null and joined_count + 1 >= capacity
                         then 'closed'::post_status else status end
     where id = p_post;
    perform ensure_group_conversation(p_post, p.user_id, uid, p.title);
    perform notify(p.user_id, 'post', 'Yeni katılımcı', p.title, jsonb_build_object('post_id', p_post));
    return 'joined';
  end if;

  insert into post_responses (post_id, user_id, status, message) values (p_post, uid, 'pending', p_message);
  perform notify(p.user_id, 'post', 'İlanınıza yeni talep geldi', p.title, jsonb_build_object('post_id', p_post));
  return 'pending';
end $$;

create or replace function public.respond_post(p_post uuid, p_user uuid, p_accept boolean)
returns uuid language plpgsql security definer set search_path = public as $$
declare uid uuid := require_student(); p community_posts; cid uuid;
begin
  select * into p from community_posts where id = p_post for update;
  if not found or p.user_id <> uid then raise exception 'Bu ilan üzerinde yetkiniz yok.'; end if;
  if not exists (select 1 from post_responses where post_id = p_post and user_id = p_user and status = 'pending') then
    raise exception 'Bekleyen talep bulunamadı.';
  end if;
  if p_accept then
    update post_responses set status = 'accepted' where post_id = p_post and user_id = p_user;
    update community_posts set joined_count = joined_count + 1 where id = p_post;
    if p.kind in ('cargo', 'borrow') then
      update community_posts set status = 'closed' where id = p_post;
    end if;
    cid := ensure_pair_conversation('post', p_post, uid, p_user, p.title);
    perform notify(p_user, 'post', 'Talebiniz onaylandı', p.title,
      jsonb_build_object('post_id', p_post, 'conversation_id', cid));
    return cid;
  end if;
  update post_responses set status = 'rejected' where post_id = p_post and user_id = p_user;
  perform notify(p_user, 'post', 'Talebiniz reddedildi', p.title, jsonb_build_object('post_id', p_post));
  return null;
end $$;

-- ---------------------------------------------------------------------
-- Günlük yemekhane yorum saat penceresi (Europe/Istanbul)
-- 06:00–16:00: kahvalti | 16:00–23:00: aksam | diğer saatler: kapalı (null)
-- ---------------------------------------------------------------------
create or replace function public.current_meal_comment_kind(p_ts timestamptz default now()) returns meal_kind
language sql stable set search_path = public as $$
  select case
    when (p_ts at time zone 'Europe/Istanbul')::time >= time '06:00'
         and (p_ts at time zone 'Europe/Istanbul')::time < time '16:00' then 'kahvalti'::meal_kind
    when (p_ts at time zone 'Europe/Istanbul')::time >= time '16:00'
         and (p_ts at time zone 'Europe/Istanbul')::time < time '23:00' then 'aksam'::meal_kind
    else null
  end
$$;

-- ---------------------------------------------------------------------
-- Öğrenci toplu forumu: maks. 3 gün ömür, yorum süresi ve sayaç bakımı
-- ---------------------------------------------------------------------
create or replace function public.enforce_forum_topic_expiry() returns trigger
language plpgsql as $$
begin
  if new.expires_at is null or new.expires_at > new.created_at + interval '3 days' then
    new.expires_at := new.created_at + interval '3 days';
  end if;
  return new;
end $$;

create trigger trg_enforce_forum_topic_expiry
  before insert on public.forum_topics
  for each row execute function public.enforce_forum_topic_expiry();

create or replace function public.check_forum_comment_insert() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.user_id := auth.uid();
  if not exists (select 1 from forum_topics where id = new.topic_id and expires_at > now()) then
    raise exception 'Bu forum başlığının süresi dolmuş.';
  end if;
  if new.parent_comment_id is not null and not exists (
    select 1 from forum_comments where id = new.parent_comment_id and topic_id = new.topic_id
  ) then
    raise exception 'Yanıtlanan yorum bu başlığa ait değil.';
  end if;
  return new;
end $$;

create trigger trg_check_forum_comment_insert
  before insert on public.forum_comments
  for each row execute function public.check_forum_comment_insert();

create or replace function public.sync_forum_reply_count() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_topic uuid := coalesce(new.topic_id, old.topic_id);
begin
  update forum_topics
  set reply_count = (select count(*) from forum_comments where topic_id = v_topic)
  where id = v_topic;
  return null;
end $$;

create trigger trg_sync_forum_reply_count
  after insert or delete on public.forum_comments
  for each row execute function public.sync_forum_reply_count();

-- ---------------------------------------------------------------------
-- Mezat (Satılık / Kiralık): atomik ilan oluşturma (zorunlu gizli telefon) + sohbet başlatma
-- ---------------------------------------------------------------------
create or replace function public.create_mezat_item(
  p_listing_type  text,
  p_category      text,
  p_title         text,
  p_description   text,
  p_price         numeric,
  p_rental_period text,
  p_phone         text,
  p_photo_urls    text[] default '{}'
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_item_id uuid;
  v_digits text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
begin
  perform require_student();
  if char_length(v_digits) < 10 then
    raise exception 'İlan açmak için geçerli bir telefon numarası zorunludur.';
  end if;
  if p_listing_type = 'kiralik' and coalesce(p_rental_period, '') not in ('gunluk', 'haftalik', 'aylik') then
    raise exception 'Kiralık ilanlarda kira periyodu seçilmelidir.';
  end if;
  insert into mezat_items (user_id, dormitory_id, listing_type, category, title, description, price, rental_period, photo_urls)
  values (
    auth.uid(),
    my_dorm(),
    p_listing_type,
    coalesce(nullif(trim(p_category), ''), 'Diğer'),
    trim(p_title),
    trim(p_description),
    p_price,
    case when p_listing_type = 'kiralik' then p_rental_period else null end,
    coalesce(p_photo_urls, '{}')
  )
  returning id into v_item_id;

  insert into mezat_contacts (item_id, owner_id, contact_phone)
  values (v_item_id, auth.uid(), trim(p_phone));
  return v_item_id;
end $$;
grant execute on function public.create_mezat_item(text, text, text, text, numeric, text, text, text[]) to authenticated;

create or replace function public.start_mezat_chat(p_item_id uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_item mezat_items;
  v_conv uuid;
begin
  perform require_student();
  select * into v_item from mezat_items where id = p_item_id and status = 'active';
  if not found then raise exception 'İlan bulunamadı veya artık aktif değil.'; end if;
  if v_item.user_id = auth.uid() then raise exception 'Kendi ilanına mesaj gönderemezsin.'; end if;

  select c.id into v_conv
  from conversations c
  where c.kind = 'mezat'
    and c.ref_id = p_item_id
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = auth.uid())
    and exists (select 1 from conversation_members m where m.conversation_id = c.id and m.user_id = v_item.user_id)
  limit 1;

  if v_conv is not null then return v_conv; end if;

  insert into conversations (kind, ref_id, title, is_group)
  values ('mezat', p_item_id, 'Mezat: ' || left(v_item.title, 60), false)
  returning id into v_conv;

  insert into conversation_members (conversation_id, user_id)
  values (v_conv, auth.uid()), (v_conv, v_item.user_id);
  return v_conv;
end $$;
grant execute on function public.start_mezat_chat(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Süresi dolanları temizle (pg_cron: her 15 dk)
-- ---------------------------------------------------------------------
create or replace function public.cleanup_expired() returns void
language plpgsql security definer set search_path = public as $$
begin
  update community_posts set status = 'closed' where status = 'open' and expires_at < now();
  delete from community_posts where kind in ('game', 'borrow') and expires_at < now() - interval '1 day';
  update swap_listings set status = 'archived' where status = 'active' and expires_at < now();
  delete from forum_topics where expires_at <= now();
  delete from meal_comments where meal_date < (now() at time zone 'Europe/Istanbul')::date - 7;
  delete from notifications where created_at < now() - interval '60 days';
end $$;

-- ---------------------------------------------------------------------
-- Mesajlaşma: gönderen üye olmalı, engelli kullanıcı yazamaz
-- ---------------------------------------------------------------------
create or replace function public.check_message_sender() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.sender_id := auth.uid();
  if not is_conversation_member(new.conversation_id)
     or exists (select 1 from profiles where id = auth.uid() and is_blocked) then
    raise exception 'Bu sohbete mesaj gönderemezsiniz.';
  end if;
  return new;
end $$;

create trigger trg_check_message_sender
  before insert on public.messages
  for each row execute function public.check_message_sender();

-- ---------------------------------------------------------------------
-- GÖRÜNÜMLER (sahip yetkisiyle çalışır; filtreler içeride uygulanır)
-- ---------------------------------------------------------------------

-- Öğrencilerin birbirinin açık profilini (ad, bölüm, sınıf) görmesi için
create view public.public_profiles as
select p.id, p.full_name, p.department, p.class_year, p.is_verified, p.dormitory_id, p.avatar_url
from profiles p
where p.role = 'student' and (is_active_student() or is_admin());

-- Yemek özet istatistikleri (ortalama puan, katılım oranları)
create view public.meal_stats as
select m.id as meal_id,
       m.dormitory_id,
       coalesce((select round(avg(r.rating)::numeric, 2) from meal_ratings r where r.meal_id = m.id), 0) as avg_rating,
       (select count(*) from meal_ratings r where r.meal_id = m.id) as rating_count,
       (select count(*) from meal_attendance a where a.meal_id = m.id and a.ate_in_cafeteria) as ate_in,
       (select count(*) from meal_attendance a where a.meal_id = m.id and not a.ate_in_cafeteria) as ate_out
from meals m
where m.dormitory_id = my_dorm() or is_admin();

-- Menü talepleri: +1 destek sayısı ve kendi desteğim
create view public.meal_request_view as
select r.id, r.dormitory_id, r.body, r.created_at,
       (select count(*) from meal_request_supports s where s.request_id = r.id) as support_count,
       exists (select 1 from meal_request_supports s where s.request_id = r.id and s.user_id = auth.uid()) as supported_by_me,
       (r.user_id = auth.uid()) as is_mine
from meal_requests r
where r.dormitory_id = my_dorm() or is_admin();

-- Personelin gördüğü biletler: anonim biletlerde kimlik ve oda gizlenir
create view public.staff_tickets as
select t.id, t.dormitory_id, t.kind, t.category, t.block_name,
       case when t.is_anonymous then null else t.room_no end as room_no,
       t.description, t.photo_urls, t.status, t.is_anonymous,
       case when t.is_anonymous then null else (select p.full_name from profiles p where p.id = t.user_id) end as requester_name,
       t.created_at, t.updated_at
from tickets t
where is_admin() or (is_staff() and t.dormitory_id = my_dorm());

create view public.staff_ticket_events as
select e.id, e.ticket_id, e.author_is_staff, e.status, e.message, e.created_at
from ticket_events e join tickets t on t.id = e.ticket_id
where is_admin() or (is_staff() and t.dormitory_id = my_dorm());

-- Mekan puan ortalamaları
create view public.place_view as
select pl.*,
       coalesce((select round(avg(v.rating)::numeric, 2) from place_votes v where v.place_id = pl.id), 0) as avg_rating,
       (select count(*) from place_votes v where v.place_id = pl.id) as vote_count,
       (select v.rating from place_votes v where v.place_id = pl.id and v.user_id = auth.uid()) as my_rating
from places pl
where is_active_student() or is_admin();

-- Sistem yöneticisi raporları
create view public.admin_ticket_stats as
select d.id as dormitory_id, d.name as dormitory_name, t.kind, t.status, count(*) as total
from tickets t join dormitories d on d.id = t.dormitory_id
where is_admin()
group by d.id, d.name, t.kind, t.status;
