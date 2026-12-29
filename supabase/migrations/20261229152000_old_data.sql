-- A guest is a user without an email, made at the first start of the app. When
-- the app is uninstalled, nobody can sign in as that guest again, so nobody
-- could ever delete what is left of them. It goes after a year.
--
-- A phone that comes back later loses nothing of its inn, which it keeps
-- itself. The app gets a new guest, only friends have to be added again.

create extension if not exists pg_cron;

-- Returns how many are gone. A phone in use renews its session every time the
-- app is open for a while.
create function private.delete_idle_guests() returns integer
language plpgsql volatile set search_path = ''
as $$
declare
  long_ago constant timestamptz := now() - interval '1 year';
  gone integer;
begin
  delete from auth.users as guest
  where guest.is_anonymous
    and guest.email is null
    and greatest(guest.created_at, guest.last_sign_in_at) < long_ago
    and not exists (
      select from auth.sessions
      where sessions.user_id = guest.id
        and greatest(
          sessions.created_at, sessions.updated_at,
          sessions.refreshed_at at time zone 'utc'
        ) >= long_ago
    );
  get diagnostics gone = row_count;
  return gone;
end;
$$;

-- Supabase's own log of sign-ins can name an email, and knows nothing of an
-- account that is deleted.
create function private.delete_old_sign_ins() returns void
language sql volatile set search_path = ''
as $$
  delete from auth.audit_log_entries where created_at < now() - interval '30 days';
$$;

select cron.schedule(
  'delete idle guests', '17 3 * * *', 'select private.delete_idle_guests()'
);
select cron.schedule(
  'delete old sign-ins', '27 3 * * *', 'select private.delete_old_sign_ins()'
);
