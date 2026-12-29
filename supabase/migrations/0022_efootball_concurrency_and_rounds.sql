-- eFootball Turnuvası: eşzamanlı yazma çakışmalarını önlemek için iyimser kilit (version) ve atomik RPC.

alter table public.efootball_tournaments
  add column if not exists version integer not null default 1;

create or replace function public.save_efootball_tournament_atomic(
  p_id text,
  p_expected_version integer,
  p_state jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
  v_cur_version integer;
  v_cur_state jsonb;
begin
  if v_uid is null then
    raise exception 'Oturum gerekli.';
  end if;

  if not exists (
    select 1 from public.profiles p
    where p.id = v_uid and not p.is_blocked
  ) then
    raise exception 'Yetkisiz veya engelli hesap.';
  end if;

  select version, state
  into v_cur_version, v_cur_state
  from public.efootball_tournaments
  where id = p_id
  for update;

  if not found then
    insert into public.efootball_tournaments (id, state, version, updated_by, updated_at)
    values (p_id, p_state, 1, v_uid, now());
    return jsonb_build_object('ok', true, 'version', 1);
  end if;

  if p_expected_version is not null and v_cur_version <> p_expected_version then
    return jsonb_build_object(
      'ok', false,
      'conflict', true,
      'version', v_cur_version,
      'state', v_cur_state
    );
  end if;

  update public.efootball_tournaments
  set state = p_state,
      version = v_cur_version + 1,
      updated_by = v_uid,
      updated_at = now()
  where id = p_id;

  return jsonb_build_object('ok', true, 'version', v_cur_version + 1);
end;
$$;

grant execute on function public.save_efootball_tournament_atomic(text, integer, jsonb) to authenticated;
