-- Mezat ilan açılışında zorunlu telefon doğrulaması kaldırıldı.
-- Uygulama doğrudan mezat_items tablosuna (mezat_items_insert RLS'si ile) ekleme yapar;
-- eski RPC çağrılarıyla uyum için create_mezat_item içindeki telefon zorunluluğu da kaldırılmıştır.

create or replace function public.create_mezat_item(
  p_listing_type  text,
  p_category      text,
  p_title         text,
  p_description   text,
  p_price         numeric,
  p_rental_period text,
  p_phone         text default null,
  p_photo_urls    text[] default '{}'
) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_item_id uuid;
  v_digits text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
begin
  perform require_student();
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

  if char_length(v_digits) >= 10 then
    insert into mezat_contacts (item_id, owner_id, contact_phone)
    values (v_item_id, auth.uid(), trim(p_phone));
  end if;
  return v_item_id;
end $$;
grant execute on function public.create_mezat_item(text, text, text, text, numeric, text, text, text[]) to authenticated;
