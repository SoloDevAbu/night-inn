-- What has to go after a while goes at night. docs/PRIVACY.md promises these
-- times, so change both together.

create extension if not exists pg_cron;

-- A guest is a user without an email, made at the first start of the app. When
-- the app is uninstalled, nobody can sign in as that guest again, so nobody
-- could ever delete what is left of them. It goes after a year.
--
-- A phone that comes back later still has its own inn, and the app sends it
-- again under a new guest. A shared inn exists only here, so guests who have one
-- stay.
--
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
    )
    and not exists (
      select from public.shared_inn_members where user_id = guest.id
    );
  get diagnostics gone = row_count;
  return gone;
end;
$$;

-- An email that nobody confirmed can be a typo, and so belong to a stranger who
-- cannot delete it. Codes work for an hour.
create function private.delete_unconfirmed_emails() returns void
language sql volatile set search_path = ''
as $$
  -- Someone who was signed out and typed it.
  delete from auth.users
  where not is_anonymous
    and email_confirmed_at is null
    and phone_confirmed_at is null
    and last_sign_in_at is null
    and greatest(created_at, confirmation_sent_at) < now() - interval '1 day';

  -- A guest who typed it. The guest stays.
  update auth.users
  set email_change = '', email_change_token_new = '', email_change_token_current = '',
    email_change_confirm_status = 0
  where email_change <> ''
    and coalesce(email_change_sent_at, created_at) < now() - interval '1 day';

  delete from auth.one_time_tokens
  where created_at < (now() at time zone 'utc') - interval '1 day';
$$;

create function private.delete_old_rows() returns void
language sql volatile set search_path = ''
as $$
  -- Supabase's own log of sign-ins can name an email, and knows nothing of an
  -- account that is deleted.
  delete from auth.audit_log_entries where created_at < now() - interval '30 days';

  delete from private.past_people where parted_on < private.past_people_since();
  delete from private.story_reports
  where reported_on < (now() at time zone 'utc')::date - 365;

  -- Only today counts for a limit. Older days could tell who reported a story.
  delete from private.function_uses where day < (now() at time zone 'utc')::date;

  -- Only the opened ones of the day are needed, for the limit.
  delete from public.gifts
  where opened_at is not null and sent_on < (now() at time zone 'utc')::date - 30;

  -- The app only shows this week and the last one.
  delete from public.challenges where week < (now() at time zone 'utc')::date - 30;

  -- The functions that write these delete old ones too, but only of someone who
  -- still has a shared inn. Nights count for 8 days.
  delete from private.shared_inn_nights
  where night < (now() at time zone 'utc')::date - 30;
  delete from private.shared_inn_payments
  where paid_on < (now() at time zone 'utc')::date - 60;
$$;

select cron.schedule(
  'delete idle guests', '17 3 * * *', 'select private.delete_idle_guests()'
);
select cron.schedule(
  'delete unconfirmed emails', '27 3 * * *', 'select private.delete_unconfirmed_emails()'
);
select cron.schedule('delete old rows', '37 3 * * *', 'select private.delete_old_rows()');
