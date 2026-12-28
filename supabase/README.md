# Backend

Supabase holds accounts, everything that friends share, a private backup of the
game, and what the user has paid for. The app works without it.

## Working on it

Needs Docker and the [Supabase CLI](https://supabase.com/docs/guides/local-development),
in the version that `.github/workflows/supabase.yml` names.

```sh
supabase db start   # An empty local database with every migration
supabase db reset   # The same again after changing a migration
supabase test db
supabase db lint --schema public,private --level warning --fail-on warning
supabase start      # Everything, including sign-in and the API
```

- A migration that is on `main` never changes. Add a new one with
  `supabase migration new <name>`.
- New tables and functions are closed. Turn on row level security, grant only
  what the app needs, and write a policy for each grant.
- Put helpers in the `private` schema, which the API does not expose. A
  `security definer` function sets `search_path = ''` and takes the user from
  `auth.uid()`, never from an argument. The exception is a function that only
  the service role may call.
- Users who have not made an account yet are signed in anonymously. They have
  the role `authenticated` too. The role `anon` can do nothing.
- Each test file starts with `\ir helpers.psql`, runs in a transaction and rolls
  back. Test what must be denied, with the exact error, so that a test cannot
  pass for the wrong reason.

## Who writes what

| Tables | Written by |
| --- | --- |
| `profiles` | Created on sign-up. The app changes the name |
| `inns`, `saves` | The app. The phone's copy wins |
| `gifts` | The app sends and opens them. One of each kind per friend and day |
| `friendships`, `shared_inn_members`, `challenge_group_members` | Functions add people, the app can only leave |
| `shared_inns`, `shared_inn_areas`, `shared_inn_decorations`, `challenge_groups`, `challenges` | Functions only |
| `challenge_progress` | The app, for the user's own nights while the week is open |
| `entitlements`, `owned_packs` | The service role only |

`delete_account()` removes the signed-in user and all of their data.
`count_function_use()` limits how often an Edge Function runs per day, for each
user and for all users together. Always set both: anyone can get a new user for
free. When it returns false, fall back to something that costs nothing.

## Signing in

Everyone starts as an anonymous user. An email is confirmed with a code of six
digits that is typed into the app, so no link has to open it. That is why all
three email templates in `config.jsonc` show the code and hold no link. Adding a
new email keeps the user's id. An email that has an account signs in to it, and
the app deletes the anonymous user that is left over.

`lib/data/remote/` holds the app's side. An account has one phone at a time:
signing in on another one ends all other sessions. A token outlives its session
by up to an hour, so `inns` and `saves` also check that the session still exists.

## What the app must take care of

- `saves.payload` is not checked. Build it from named fields, and test that no
  recording, transcript, sleep log or app name can end up in it.
- The lists in `inns` have a fixed format, described above the functions that
  check it in the solo inn migration.
- A name is refused (error `23514`) if it looks blank or holds control or
  invisible formatting characters. Clean it before sending.
- `delete_account()` can fail with `deadlock detected` (error `40P01`) when
  several members of the same groups delete their accounts at once. Nothing is
  deleted then, so try again.
