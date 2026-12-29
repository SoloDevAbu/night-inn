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

## Edge Functions

Each folder in `functions/` is one function, with its own `deno.json` and
`deno.lock`. CI runs its two tasks, for which you need
[Deno](https://docs.deno.com/runtime/):

```sh
cd supabase/functions/morning_story
deno task test              # Format, lint, types and unit tests
deno task test:local-stack  # On the local Supabase, with a stand-in for other servers
```

The second one needs this in `supabase/functions/.env`, which Git ignores,
before `supabase start`, and `API_URL` and `PUBLISHABLE_KEY` from
`supabase status --output env` in the environment:

```sh
ANTHROPIC_API_KEY=fake
ANTHROPIC_BASE_URL=http://host.docker.internal:8787
REVENUECAT_SECRET_KEY=fake
REVENUECAT_WEBHOOK_SECRET=whsec_test
REVENUECAT_API_URL=http://host.docker.internal:8788
```

`test/journeys/on_server.dart` plays whole apps against the same local server,
with the same file, and reads sign-in codes from Mailpit.

On the hosted platform, `auth: "user"` only accepts sign-ins signed with an
asymmetric key such as `ES256`. With the legacy `HS256` key every call gets status
401, and the local stack does not show it.

### morning_story

`POST` the stats of one settled night as a signed-in user. `stats.ts` lists the
fields and their limits. They are all required, and anything else is refused with
status 400, so clamp large numbers before sending.

```json
{"grade": "good", "minutesAsleep": 431, "minutesPlanned": 480, "minutesLate": 12, "slips": 1, "streak": 4}
```

The answer is `{"story": "...", "source": "ai"}`. The source is `prewritten` if
there is no AI key, a limit is reached, or the AI fails or takes longer than 15
seconds. Nothing is stored, so asking again gives another story and counts as
another use. Keep the story on the phone.

Claude gets the stats and a random detail, such as "a lost umbrella", but nothing
that says whose night it was. The function logs neither stats nor stories.
The default model requires that Anthropic keeps requests for 30 days.

| Secret | Meaning | If missing |
| --- | --- | --- |
| `ANTHROPIC_API_KEY` | Key for the Claude API | Every story is prewritten |
| `MORNING_STORY_DAILY_LIMIT` | AI stories per day for all users together | 200 |
| `MORNING_STORY_MODEL` | Claude model | `claude-opus-5-6` |

Each user gets at most 3 AI stories per day.

### revenuecat_webhook

RevenueCat calls this when something about a purchase changes. The function
checks the signature, then asks RevenueCat what each user in the event owns now,
and saves that with `record_purchases()`. The event itself is only a hint, so
events may arrive twice, late or in the wrong order. Any answer but 200 makes
RevenueCat try again, up to five times in about 80 minutes.

The app does not wait for this: it asks the store itself. These tables are for
what the server has to decide. A purchase made before the phone had a user on
the server shows up here with its next event, at the latest with the renewal.

| Secret | Meaning | If missing |
| --- | --- | --- |
| `REVENUECAT_WEBHOOK_SECRET` | Signing secret of the webhook | Every call gets status 503 |
| `REVENUECAT_SECRET_KEY` | Secret API key (v1), to look up customers | Every call gets status 503 |
| `REVENUECAT_API_URL` | Only for tests | The real RevenueCat |

The entitlement is `plus`, the subscriptions are `plus_monthly` and
`plus_yearly`, and a decoration pack is `pack_` and its id.

## Who writes what

| Tables | Written by |
| --- | --- |
| `profiles` | Created on sign-up. The app changes the name |
| `inns`, `saves` | The app. The phone's copy wins |
| `gifts` | The app sends and opens them, see [Friends](#friends) |
| `friend_blocks` | `block_person()` adds them, the app can only take them back |
| `friendships`, `challenge_group_members` | Functions add people, the app can only leave |
| `shared_inn_invitations` | `invite_partner()` adds them, the app can only take them back |
| `shared_inns`, `shared_inn_members`, `shared_inn_areas`, `shared_inn_decorations`, `challenge_groups`, `challenges` | Functions only |
| `challenge_progress` | The app, for the user's own nights while the week is open |
| `entitlements`, `owned_packs` | `revenuecat_webhook` only |

`delete_account()` removes the signed-in user and all of their data.
`count_function_use()` limits how often an Edge Function runs per day, for each
user and for all users together. Always set both: anyone can get a new user for
free. When it returns false, fall back to something that costs nothing.

## Friends

`friend_code()` gives the user a code of eight characters. Whoever types it in
with `add_friend()` within a week becomes a friend. That function returns one of
these: `added`, `already_friends`, `own_code`, `unknown_code`, `blocked`, `full`
(30 friends), `friend_full` or `too_many_tries` (20 a day). A user who was
blocked gets `unknown_code`, so that nobody is told.

The view `friend_list` holds the friends, and in `sent_kinds` what each cannot
get from the user right now. A gift is a present (the id of a decoration), a
guest, a prank (a monster) or help with a repair (an area). There can be one of
each kind per friend and day, and only once the last one was opened. The server
does not know who owns what, so the app that opens a gift decides what it is
worth.

Whoever ends a friendship or blocks someone gets a new code, so that the other
one cannot come back with the old one.

`block_person()` ends the friendship, takes away unopened gifts and can report
the person. It works for people whom the user can see, and for 30 days after
that. When a friendship ends or somebody leaves a group, triggers write down for
both sides whom they knew, with the names of that time. `past_people()` lists
them. So nobody escapes a report by leaving first.

Reports are for the owner of the app, who finds them in the Supabase dashboard,
in the table `friend_reports` of the schema `private`. To take away a bad name,
run this in the SQL editor:

```sql
update public.profiles set display_name = 'Innkeeper' where id = '<reported_id>';
update public.inns set name = 'Night Inn' where owner_id = '<reported_id>';
```

The app can set the inn's name again. For someone who keeps doing that, delete
the user under Authentication.

Friends must not learn when somebody sleeps. That is why `inns.updated_at` cannot
be read, nor `gifts.sent_at`, and `gifts.opened_at` only holds the day. The same
goes for when somebody joined a group or a shared inn. Keep it that way when you
add something that friends can see.

## Challenge groups

`create_challenge_group()` starts a group, and `challenge_group_code()` gives any
member a code that lets others in for a week. A group has eight seats, and a user
can be in three groups. `join_challenge_group()` returns `joined`, `already_in`,
`unknown_code`, `blocked`, `full`, `too_many_groups` or `too_many_tries`. The
members do not have to be friends. They see each other's names and how many
nights of the week count. Nobody is shown which nights, or a time. But someone who
looks often can tell from the number going up that a night counted, and roughly
when that phone sent it, which is usually in the morning. The same goes for the
coins and the damage that a night brings to a shared inn.

`start_challenges(monday)` gives each of the user's groups a challenge for that
week, once there are two members. The kind changes every week. The target is a
number of nights per member. It follows the size of the group until the first
night counts, and can only shrink after that. The app then writes the user's own
nights to `challenge_progress`, and pays the reward itself. Once the nights reach
the target, `challenges.is_won` stays true. Otherwise somebody who leaves would
take the win of the others along.

Each phone decides by itself which of its nights count, and sends only how many.
So the server cannot tell whether the number is true. The phone also keeps the limit of three
rewards a week. A new phone does not know which rewards the old one has
collected, so there the rewards of this week and the last one can be collected
again.

## The shared inn

A user can run one inn together with one friend. `open_shared_inn()` opens it,
`invite_partner()` asks a friend and `join_shared_inn()` says yes. If they had an
inn alone, it moves in: the better one of each room stays, the coins are added up
and the decorations go into storage.

The server keeps the inn, so that two phones cannot undo each other's changes.
The app reads `shared_inns.version` and sends it along with every change to the
rooms (`save_shared_area()`) and decorations (`save_shared_decoration()`). If
something else happened in between, the answer is `changed`, nothing is paid and
the app loads the inn again. The rules and prices are in the app. The server only
makes sure that nothing is lost: levels never fall, and only bad nights break
things. `add_shared_night()` brings in what a night of either partner did, once.

`leave_partner()` ends the partnership, and is the only way out. Nobody loses an
inn over it: whoever leaves moves to a copy, and the other one keeps the old one.
The coins are split in half, and copied decorations keep their `origin`. So
leaving and coming back doubles nothing.

`give_shared_coins()` takes an id that the app makes up. Send the same one again
until an answer comes.

## What a block does to groups and shared inns

- Partners have to be friends. When a friendship ends, with or without a block,
  the partnership ends as if the user had left, and open invitations between the
  two are gone.
- Whoever blocks someone leaves the challenge groups that both are in. The other
  one stays. Otherwise a block would tell them, and every member could throw out
  every other.
- Nobody can join a group that has someone in it whom they blocked (`blocked`) or
  who blocked them (`unknown_code`, so that they are not told).
- `friend_blocks.shared_names` and the report keep the names of the groups and the
  inn that the two shared. To take away a bad one:

```sql
update public.challenge_groups set name = 'Night Owls' where name = '<name>';
update public.shared_inns set name = 'Night Inn' where name = '<name>';
```

## Reports about stories

`report_story()` keeps the text of a story by the AI that a user found offensive
in `private.story_reports`, without the user and for a year. Read them there. If
they show a pattern, change the instructions in
`functions/morning_story/`. Removing the secret `ANTHROPIC_API_KEY` stops all
stories by the AI at once. A user can send 5 a day, and all users together 1000.
Beyond that the function returns false.

## What is deleted by itself

Three jobs of `pg_cron` run every night. The times are promises of
`docs/PRIVACY.md`, so change both together.

- `delete_idle_guests()`: guests without an email who have not used the app for a
  year. Guests with a shared inn stay, because that inn exists only here.
- `delete_unconfirmed_emails()`: emails that were typed but not confirmed, a day
  after the last code.
- `delete_old_rows()`: rows that are of no use any more, such as people from
  before after 30 days. When you add a table with dates or counts of what
  someone does, add it here.

Supabase itself keeps the internet address of a phone in `auth.sessions` until the
session ends.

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
