-- Saves what the store says that a user has bought. Called by the
-- revenuecat_webhook function.
--
-- Answers can arrive in the wrong order, so an older one changes nothing.
-- Returns false then, and also if the user has deleted their account.
create function public.record_purchases(
  for_user uuid,
  new_plan text,
  new_expires_at timestamptz,
  new_pack_ids text[],
  new_checked_at timestamptz
) returns boolean
language plpgsql security definer set search_path = ''
as $$
begin
  -- Keeps the account from being deleted halfway.
  perform from public.profiles where id = for_user for key share;
  if not found then
    return false;
  end if;

  -- Locks the row, so that calls for one user run one after the other.
  insert into public.entitlements as known (user_id, plan, expires_at, checked_at)
  values (for_user, new_plan, new_expires_at, new_checked_at)
  on conflict (user_id) do update
    set plan = excluded.plan,
        expires_at = excluded.expires_at,
        checked_at = excluded.checked_at
    where known.checked_at <= excluded.checked_at;
  if not found then
    return false;
  end if;

  delete from public.owned_packs
  where user_id = for_user and pack_id <> all (new_pack_ids);
  insert into public.owned_packs (user_id, pack_id)
  select for_user, pack from unnest(new_pack_ids) as pack
  on conflict do nothing;
  return true;
end;
$$;

grant execute on function
  public.record_purchases(uuid, text, timestamptz, text[], timestamptz)
  to service_role;
