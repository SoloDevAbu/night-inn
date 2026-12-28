-- An access token stays valid for up to an hour after its session has ended.
-- The solo inn belongs to one phone at a time, so a phone that was replaced
-- must not write in that hour. It would mix its inn into the backup of the
-- phone that took over.
create function private.has_live_session() returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select from auth.sessions
    where id = (auth.jwt() ->> 'session_id')::uuid and user_id = auth.uid()
  );
$$;

grant execute on function private.has_live_session() to authenticated;

create policy "Only while signed in" on public.saves
  as restrictive for all to authenticated
  using ((select private.has_live_session()))
  with check ((select private.has_live_session()));

create policy "Only while signed in" on public.inns
  as restrictive for all to authenticated
  using ((select private.has_live_session()))
  with check ((select private.has_live_session()));
