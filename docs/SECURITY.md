# Security and privacy review

Task 5C, 29 December 2026. What users are told is in [PRIVACY.md](PRIVACY.md),
which the app shows too. Change that file first when the app starts to keep or
send something new, and then the answers for Google below.

Google's help pages could not be opened from where this was written. What this
page says about its rules comes from search results, so compare it with the forms
in the Play Console.

## What leaves the phone

| Data | Goes to | When |
| --- | --- | --- |
| Name, rooms, damage, decorations and last 12 guests of the inn | Supabase | First start with a connection, before there is an email |
| Email | Supabase, and the email service | The user adds it |
| Coins, streak, and guests with the days of their first and last visit | Supabase | Once there is an email |
| Name, friends, gifts, groups, shared inn, blocks, and reports with who sent them | Supabase | The user uses them |
| Internet address and kind of app, kept with the session until it ends | Supabase | Always, also for guests |
| How often something with a limit was done today, such as friend codes, joining, inviting, stories and reports | Supabase | The user does it. Gone the next night |
| Days of nights that count for a shared inn, kept 30 days, and the number of nights per week for a group, kept about a month | Supabase | The user is in one |
| Grade, minutes slept, planned and late, slips and streak of one night | Supabase function, then Anthropic without the user | Stories by an AI are on |
| Text of a story, without the user | Supabase | The user reports it |
| Which features are used and when, with a random id | PostHog | Usage is on |
| Kind and place of an error, without its message | Sentry | Crash reports are on |
| Purchases, country of the store, versions, model and language of the phone | Google Play and RevenueCat | The user opens the shop for Plus or packs, or has bought something |
| Plan, its end and packs, with the account | Supabase, from RevenueCat | The user has bought something |
| Diagnostics of Google's billing library | Google | As above |
| Sleep times with breaks | Health Connect, on the phone | "Save my nights" is on |

Audio, transcripts and app names go nowhere. Recording is off until the user
turns it on. Deleting a clip removes the file, its text and its row, and the
database overwrites what it deletes.

## What was wrong and is fixed

| Found | Now |
| --- | --- |
| Someone who ended a friendship or left a group first could not be blocked or reported any more | Both sides find each other in "People from before" for 30 days |
| Nobody agreed to any rules before others saw their names | House rules come before everything with other people |
| A story by the AI could not be reported in the app | "Report this story" below it |
| The privacy policy was not in the app, and the page for Health Connect had words of its own | Both show `docs/PRIVACY.md` |
| Many things stayed on the server for ever: guests of uninstalled apps, emails that nobody confirmed, the log of sign-ins, dates of shared nights after leaving, old challenges, opened gifts, daily counts | Jobs delete them every night. The times are in `20261229152000_old_data.sql` |
| The app did not say that the backup shows days of visits, or that the inn is on the server before there is an email | Account and the welcome say it |

## Permissions

From the merged manifest of the release build.

| Permission | Why | Asked |
| --- | --- | --- |
| `PACKAGE_USAGE_STATS` | Notice a blocked app at night, and take time in the chosen apps out of the sleep after an unlock | Before the first night with blocked apps |
| `SYSTEM_ALERT_WINDOW` | The block screen | Same |
| `RECORD_AUDIO`, `FOREGROUND_SERVICE_MICROPHONE` | Night recording | When it is turned on |
| `POST_NOTIFICATIONS` | Alarm, unlock button, recording notice | When one of them needs it |
| `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `FOREGROUND_SERVICE_SYSTEM_EXEMPTED` | Wake-up alarm | When the alarm needs it |
| `FOREGROUND_SERVICE_SPECIAL_USE` | Blocking apps during the night | Never, Android allows it |
| `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Rain and fireplace sounds, and the wake-up alarm | Never |
| `health.READ_SLEEP`, `health.WRITE_SLEEP` | Health Connect | When its switch is turned on |
| `BILLING` | Plus and packs | Never |
| `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `VIBRATE`, `INTERNET`, `ACCESS_NETWORK_STATE`, `FOREGROUND_SERVICE` | Alarm after a restart, night services, server | Never |

There is no accessibility service, no `QUERY_ALL_PACKAGES`, no advertising id, no
location, contacts or storage permission. The app can see only launchers, dialers
and apps with an icon.

## What other apps can reach

- `MainActivity`, the home screen widget and the privacy page are open to other
  apps. They take no input that changes anything.
- Services of our own are closed. The open ones of libraries ask for permissions
  that only Android has, except `HealthDataSdkService` of the Health Connect
  library, which comes with it.
- Videos to share are lent out one by one from a folder that holds nothing else.
- Backups by Google and moves to a new phone take nothing along, and a test
  checks that.

## Server

- Every table has row level security, and `access.test.sql` fails if a table or
  function is open that is not on its list. Tests check what must be denied.
- The keys of Anthropic and RevenueCat exist only as secrets of Edge Functions.
  The app has only keys that are made to be public.
- The story function takes six numbers and nothing else, and logs neither them
  nor stories. Its limits per user and for all users cap the cost.
- The purchase webhook checks its signature, then asks RevenueCat itself.

## Libraries

Every version in use was compared on 29 December 2026 with the public
[OSV](https://osv.dev) lists of known vulnerabilities.

| Where | Packages | Known vulnerabilities |
| --- | --- | --- |
| Dart (`pubspec.lock`) | 153 | None |
| Android (release build) | 175 | One, which cannot be reached |
| Edge Function (`deno.lock`) | 22 | None |

The one is [GHSA-xxph-c9ww-hj94](https://osv.dev/vulnerability/GHSA-xxph-c9ww-hj94)
in Guava 33.5.0, fixed in 33.7.2. It lets a manipulated stream of serialized Java
objects use up the memory. We read no such streams and Guava only comes along with
other libraries, so it can wait until they update it. Dependabot proposes updates
every month, but only a new comparison shows known vulnerabilities, so do one
before each release.

`com.google.android.datatransport` comes only with Google Play Billing, which
sends diagnostics with it.

## Known limits

- Friends, partners and group members can guess how a night went from guests,
  damage, coins and counts, and roughly when the phone reported it. They see no
  times. The policy says so.
- The server cannot check whether a night was really slept. Someone can cheat for
  coins, but reaches no data of others that way.
- Guests with a shared inn are never deleted by themselves, because the inn is only
  on the server and would be lost.
- RevenueCat keeps its record after an account is deleted. The owner deletes it by
  hand when asked.
- Somebody with the unlocked phone, or root access, can read what is on it. The
  database relies on the encryption of Android.
- Reports and requests to delete data need a person who reads them.
- None of this was tried on a real phone or with the real services.

## Answers for the Play Console

These fit an app in which all services are connected. Google counts data as
collected once it leaves the phone, also when the user has to turn it on.

### Data safety

Collected: yes. Encrypted in transit: yes. Users can ask for deletion: yes.
Accounts can be made in the app: yes, with an email and a code. Shared: no,
because the companies above work for us, and what friends see is what the user
chose to show them.

| Type | Optional | Purpose |
| --- | --- | --- |
| Email address | Yes | Account management |
| Name (the one friends see) | Yes | App functionality |
| User IDs | No | App functionality, account management, analytics |
| Purchase history | Yes | App functionality, analytics |
| Approximate location (country, from the store or the internet address, by RevenueCat) | Yes | App functionality, analytics |
| Health info (sleep numbers for stories, nights of groups and shared inns, times of a night in usage) | Yes | App functionality, analytics |
| Other user-generated content (names of the inn and groups, its look, gifts, reports) | No | App functionality |
| App interactions | Yes | Analytics |
| Crash logs | Yes | Analytics |
| Diagnostics (also those of Google Play Billing) | No | Analytics |

Not collected: audio, messages, contacts, photos, files, installed apps, precise
location, advertising id. Audio and app names are only used on the phone.

### Declarations

[RELEASE.md](RELEASE.md#what-google-play-asks-about) has the texts for the
foreground services, the alarm, the full screen and Health Connect. The rest:

| Form | Answer |
| --- | --- |
| Usage access | The user picks apps to block at night. The app has to see which one is open to block it, and measures time in those apps after an emergency unlock. Nothing of it leaves the phone |
| Target audience | 18 and over |
| User-generated content | Yes: names. Rules to accept, reporting and blocking are in the app |
| Content by AI | Yes: short morning stories, with a button to report each |
