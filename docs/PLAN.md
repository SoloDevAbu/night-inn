# Night Inn plan

The app: sleep on time and guests arrive at your haunted inn; open blocked apps
at night and monsters wreck it. Android first, offline first.

## How to use this plan

- A task may start once everything under **Needs** is `done` on `main`.
- **Owns** lists the only files a task may change, plus its matching folders
  under `test/` and `integration_test/`. Tasks that can run at the same time own
  different files.
- The pull request that finishes a task sets its own status row to `done`, links
  itself, and sets every task that it unblocks to `next`. That keeps this file
  current after every merge. Change no other row.
- `in progress` is set by the first pull request of a task that takes several.
  The thread working on a task sets it to `blocked`, with the reason, in a small
  pull request of its own.
- An empty status means the task is waiting for what it needs.
- A task may be split into several small pull requests.

### Shared files

| File | Rule |
| --- | --- |
| `pubspec.yaml`, `pubspec.lock` | 1E adds every dependency that the app needs in Phases 2 and 3. Native plugins declare their own in `packages/ni_*/`. 1D adds the workspace entries and the plugins themselves, and 1B may add its Drift dependencies. A later dependency gets its own small pull request, merged first. Each task adds the asset folders it owns to the `assets` list itself, in alphabetical order |
| `lib/app/` | 1E owns it. Later tasks add one line to the lists in `registry.dart`, which Git merges without conflicts. 2C-2 also puts its inn on the home screen in `router.dart` |
| `lib/data/providers.dart`, `lib/features/native/`, `lib/features/home/`, `lib/design/`, `test/support/` | Shared by all features. Change them in a small pull request of their own, merged first |
| `lib/data/db/` | 1B creates all tables. A later schema change is its own small pull request with a migration and a migration test |
| `android/app/` | 1E makes the host app changes that Phases 2 and 3 need, starting with the `INTERNET` permission, and 5F owns release signing. All other permissions and services go in each plugin's manifest. A later host change is its own small pull request |
| `.github/`, `tool/ci_changes.sh` | 0 and 5A. 2D-1 adds `supabase.yml` as a reusable workflow, calls it from `ci.yml` when the `supabase` output is true, and adds it to the `needs` of `ci-ok`, so its failures block merging |
| `supabase/tests/`, `supabase/config.jsonc`, `supabase/README.md`, `.github/workflows/supabase.yml` | 2D-1 creates them. A task that adds migrations or Edge Functions adds its own test files, its functions to the list in `access.test.sql`, and the config that its functions need. 2D-3 adds the step that runs the tests of all functions |
| `lib/domain/` | 1A creates it. A later task may add new files, but changes existing ones in a separate small pull request |
| `docs/NEEDS_FROM_OWNER.md`, `docs/DEVICE_TESTS.md`, `docs/ASSET_LICENSES.md` | Add your own rows only |

## Status

| Task | Status | Pull request |
| --- | --- | --- |
| 0 Foundation | done | [#1](https://github.com/SoloDevAbu/night-inn/pull/1) |
| 1A Models and game rules | done | [#4](https://github.com/SoloDevAbu/night-inn/pull/4) |
| 1B Database | done | [#7](https://github.com/SoloDevAbu/night-inn/pull/7) |
| 1C Pixel design system | done | [#3](https://github.com/SoloDevAbu/night-inn/pull/3), [#6](https://github.com/SoloDevAbu/night-inn/pull/6) |
| 1D Native interfaces and fakes | done | [#5](https://github.com/SoloDevAbu/night-inn/pull/5) |
| 1E App shell and dependencies | done | [#9](https://github.com/SoloDevAbu/night-inn/pull/9) |
| 2A-1 Blocking engine | done | [#23](https://github.com/SoloDevAbu/night-inn/pull/23) |
| 2A-2 App picker, block screen, emergency unlock | done | [#12](https://github.com/SoloDevAbu/night-inn/pull/12) |
| 2B-1 Sleep session and Open the Inn | done | [#16](https://github.com/SoloDevAbu/night-inn/pull/16) |
| 2B-2 Night recording and sound detection | done | [#20](https://github.com/SoloDevAbu/night-inn/pull/20) |
| 2B-3 Gentle alarm | done | [#21](https://github.com/SoloDevAbu/night-inn/pull/21) |
| 2B-4 Rain and fireplace sounds | done | [#15](https://github.com/SoloDevAbu/night-inn/pull/15) |
| 2B-5 Health Connect | done | [#11](https://github.com/SoloDevAbu/night-inn/pull/11) |
| 2B-6 Streaks and weekly progress | done | [#25](https://github.com/SoloDevAbu/night-inn/pull/25) |
| 2C-1 Sprites and art pipeline | done | [#18](https://github.com/SoloDevAbu/night-inn/pull/18) |
| 2C-2 Inn scene | done | [#19](https://github.com/SoloDevAbu/night-inn/pull/19) |
| 2C-3 Guests and stories | done | [#17](https://github.com/SoloDevAbu/night-inn/pull/17) |
| 2C-4 Coins, repairs, upgrades, decoration, areas | done | [#24](https://github.com/SoloDevAbu/night-inn/pull/24), [#26](https://github.com/SoloDevAbu/night-inn/pull/26) |
| 2C-5 Good nights pay off | done | [#30](https://github.com/SoloDevAbu/night-inn/pull/30) |
| 2D-1 Schema and row level security | done | [#14](https://github.com/SoloDevAbu/night-inn/pull/14) |
| 2D-2 Sign-in and sync | done | [#28](https://github.com/SoloDevAbu/night-inn/pull/28) |
| 2D-3 Morning story function | done | [#27](https://github.com/SoloDevAbu/night-inn/pull/27) |
| 2D-4 Analytics and crash reports | done | [#10](https://github.com/SoloDevAbu/night-inn/pull/10) |
| 3A Monster attacks | done | [#32](https://github.com/SoloDevAbu/night-inn/pull/32), [#35](https://github.com/SoloDevAbu/night-inn/pull/35) |
| 3B-1 Sleep talk to text | done | [#38](https://github.com/SoloDevAbu/night-inn/pull/38) |
| 3B-2 Speech bubbles and morning story | done | [#43](https://github.com/SoloDevAbu/night-inn/pull/43) |
| 3C-1 Friends, visits, gifts, pranks | done | [#33](https://github.com/SoloDevAbu/night-inn/pull/33), [#37](https://github.com/SoloDevAbu/night-inn/pull/37) |
| 3C-2 Shared inn and group challenges | done | [#40](https://github.com/SoloDevAbu/night-inn/pull/40), [#44](https://github.com/SoloDevAbu/night-inn/pull/44), [#47](https://github.com/SoloDevAbu/night-inn/pull/47) |
| 3D-1 Home screen widget | done | [#34](https://github.com/SoloDevAbu/night-inn/pull/34) |
| 3D-2 Morning reveal export | done | [#46](https://github.com/SoloDevAbu/night-inn/pull/46), [#48](https://github.com/SoloDevAbu/night-inn/pull/48) |
| 3E-1 Subscriptions and paywall | done | [#36](https://github.com/SoloDevAbu/night-inn/pull/36) |
| 3E-2 Decoration packs | done | [#42](https://github.com/SoloDevAbu/night-inn/pull/42) |
| 4A Onboarding and permissions | done | [#52](https://github.com/SoloDevAbu/night-inn/pull/52) |
| 4B Daily quests | done | [#51](https://github.com/SoloDevAbu/night-inn/pull/51) |
| 4C Seasonal events | done | [#50](https://github.com/SoloDevAbu/night-inn/pull/50), [#53](https://github.com/SoloDevAbu/night-inn/pull/53), [#55](https://github.com/SoloDevAbu/night-inn/pull/55) |
| 4D Balancing | done | [#56](https://github.com/SoloDevAbu/night-inn/pull/56) |
| 4E Sound and animation polish | done | [#57](https://github.com/SoloDevAbu/night-inn/pull/57) |
| 5A Full test pass | done | [#58](https://github.com/SoloDevAbu/night-inn/pull/58) |
| 5B Performance and battery | done | [#63](https://github.com/SoloDevAbu/night-inn/pull/63) |
| 5C Security and privacy review | done | [#59](https://github.com/SoloDevAbu/night-inn/pull/59) |
| 5D Accessibility | done | [#61](https://github.com/SoloDevAbu/night-inn/pull/61) |
| 5E Crash and failure handling | done | [#62](https://github.com/SoloDevAbu/night-inn/pull/62) |
| 5F Signed release setup | done | [#60](https://github.com/SoloDevAbu/night-inn/pull/60) |
| 5G Final docs and report | done | [#66](https://github.com/SoloDevAbu/night-inn/pull/66) |

## Order

```mermaid
flowchart LR
  P0[0 Foundation] --> A1[1A Rules] & C1[1C Design] & D1[1D Native fakes]
  A1 --> B1[1B Database]
  B1 & C1 & D1 --> E1[1E App shell]
  E1 --> A2[2A Blocking] & B2[2B Night] & C2[2C Inn] & D2[2D Backend]
  A2 & C2 --> A3[3A Monsters]
  B2 & C2 & D2 --> B3[3B Sleep talk and story]
  C2 & D2 --> C3[3C Friends] & E3[3E Payments]
  B2 & C2 --> D3[3D Widget and sharing]
  B3 --> D3
  A3 & B3 & C3 & D3 & E3 --> P4[4 Polish] --> P5[5 Production]
```

## Phase 0: foundation

Flutter app, CI, coding rules and this plan.

## Phase 1: base

1A, 1C and 1D can run at the same time.

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 1A | 0 | `lib/domain/` | Pure Dart models for nights, guests, inn, damage, coins, streaks, quests, events and entitlements. Rules for scoring a night, arrivals by rarity, damage, repairs and streaks, all with injected clock and seed. Property tests prove that guests never die and progress never drops to zero |
| 1B | 1A | `lib/data/` | Drift tables, DAOs and repositories for all 1A models, one file per area. Exported schema and migration tests. Deleting recordings removes rows and files. An outbox table for sync |
| 1C | 0 | `lib/design/`, `lib/features/title/`, `assets/fonts/` | Licensed pixel font, palette, button, panel, dialog, list, slider, switch, time picker, progress bar, toast, text field, and sprite sheet loader. Golden tests, 48 dp targets, checked contrast |
| 1D | 0 | `packages/` | A pub workspace with `ni_blocking`, `ni_night`, `ni_alarm`, `ni_sounds`, `ni_health`, `ni_speech`, `ni_widget` and `ni_media`. Each has a Dart interface, a scriptable fake, contract tests and a minimal Kotlin side that builds. Kotlin unit tests run in the Android CI job |
| 1E | 1A to 1D | `lib/app/`, `lib/main.dart`, `lib/data/providers.dart`, `lib/data/app_folders.dart`, `lib/data/settings/`, `lib/features/home/`, `lib/features/native/`, `lib/features/settings/`, `pubspec.*`, `android/app/` | Routes, dependency wiring with real or fake services, settings, and all dependencies for Phases 2 and 3 locked. Startup calls `registerFontLicenses()`. The release manifest has `INTERNET`. Release build still passes |

1D may add the plugin test steps to `ci.yml`.

## Phase 2: core features

All four tracks run at the same time once Phase 1 is done.

### 2A App blocking

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 2A-1 | 1E | `packages/ni_blocking/` | Usage access plus overlay from a foreground service, only while a night is active. Survives reboot and process death. Never blocks the phone, emergency calls, settings, the launcher or Night Inn. No accessibility service. Emergency unlock is handled natively, so it works if Flutter does not |
| 2A-2 | 1E | `lib/features/blocking/`, `assets/blocking/` | App picker with search, block screen content, emergency unlock, and an attempt log kept on the phone |

### 2B Night

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 2B-1 | 1E | `lib/features/sleep/` | Bedtime and wake time per weekday, Open the Inn night mode, time slept, recovery after a restart, morning result. When the alarm is stopped and opens the app, the night ends and so does blocking |
| 2B-2 | 1E | `packages/ni_night/`, `lib/features/recording/`, `assets/models/yamnet/` | Opt-in microphone foreground service. YAMNet finds snoring and speech, only short clips are kept, and there is a storage cap. Clips can be played and deleted one by one or all at once |
| 2B-3 | 1E | `packages/ni_alarm/`, `lib/features/alarm/` | Exact alarm with a gradual volume rise, snooze, a lock screen view whose stop button opens the app, and rescheduling after reboot, clock change and time zone change |
| 2B-4 | 1E | `packages/ni_sounds/`, `lib/features/sounds/`, `assets/audio/ambient/`, `tool/audio/` | Seamless rain and fireplace loops made for this project, a mixer and a sleep timer, playing from a media playback foreground service |
| 2B-5 | 1E | `packages/ni_health/`, `lib/features/health/` | Reads and writes sleep sessions in Health Connect after consent, without duplicates, and handles it being missing or denied |
| 2B-6 | 2B-1 | `lib/features/progress/` | Streaks with a forgiving rule, weekly progress charts in pixel art |

### 2C Inn

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 2C-1 | 1E | `tool/art/`, `assets/sprites/` | A repeatable script turns source art into atlases for guests, monsters, rooms and furniture, with a manifest that 2C-2 can build against from day one |
| 2C-2 | 1E | `lib/game/inn/`, `lib/features/inn/` | Flame inn with rooms, walking guests, day and night, damage states, camera pan and zoom |
| 2C-3 | 1E | `lib/features/guests/`, `assets/content/guests/` | At least 60 guests from common to legendary, each with an original story, a collection book, and tests that check the content |
| 2C-4 | 1E, 2C-2 | `lib/features/economy/`, `assets/content/items/` | Coins, repairs, upgrades, decoration placement, and the kitchen, garden, tower and secret basement |
| 2C-5 | 2B-1, 2C-2, 2C-3, 2C-4 | `lib/features/arrivals/` | A finished good night makes guests arrive and pays coins, saved in one transaction and exactly once even if the app is killed or restarted midway. An emulator test covers it from opening the inn to the new guest in the morning |

### 2D Backend

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 2D-1 | 1E | `supabase/migrations/`, `supabase/tests/`, `supabase/config.jsonc`, `supabase/README.md`, `.github/workflows/supabase.yml`, its job in `.github/workflows/ci.yml` | Tables for profiles, friends, gifts, shared inns, challenges and entitlements. Row level security on all of them. CI runs denied-access tests on a local Supabase, and a failure turns `CI OK` red |
| 2D-2 | 2D-1 | `lib/data/remote/`, `lib/features/account/` | Anonymous start, account upgrade, sign out, account deletion, and outbox sync. The phone wins for the solo inn and the server wins for shared data |
| 2D-3 | 2D-1 | `supabase/functions/morning_story/` | Accepts sleep stats only, through a strict schema. Rate limit, timeout and a prewritten story when the AI is unavailable |
| 2D-4 | 1E | `lib/data/telemetry/`, `lib/features/telemetry/` | PostHog and Sentry behind one interface with a fixed list of events. Tests prove that private data is refused |

## Phase 3: combined features

A task starts as soon as its own needs are met.

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 3A | 2A, 2C | `lib/game/monsters/`, `lib/features/attacks/` | Opening a blocked app triggers a monster, visible damage and a repair path. Damage is capped per night and emergency unlock causes none |
| 3B-1 | 2B-2 | `packages/ni_speech/`, `assets/models/whisper/`, `lib/features/transcripts/` | whisper.cpp turns kept clips into text on the phone, in the morning once the inn is closed, and can be cancelled |
| 3B-2 | 3B-1, 2C, 2D-3 | `lib/features/morning/`, `assets/content/stories/` | Sleep talk shows as a guest's speech bubble with the real clip. The innkeeper tells a short story, with prewritten ones offline |
| 3C-1 | 2C, 2D | `lib/features/friends/`, `supabase/migrations/*_friends*`, `supabase/functions/friends_*/` | Invite codes, visits, gifts, guest and prank sending, help with repairs, block and report. Pranks cannot cause real loss |
| 3C-2 | 3C-1 | `lib/features/shared_inn/`, `lib/features/challenges/`, `supabase/migrations/*_challenges*` | One inn shared with a partner, including leaving it, and weekly group challenges |
| 3D-1 | 2B-1, 2C | `packages/ni_widget/`, `lib/features/home_widget/` | Glance widget with the live inn state, refreshed without draining the battery |
| 3D-2 | 2B, 2C, 3B-2 | `packages/ni_media/`, `lib/features/share/` | Morning reveal exported as a vertical video through MediaCodec, or as an image. Sleep talk is left out unless the user adds it each time |
| 3E-1 | 2C, 2D | `lib/features/paywall/`, `supabase/functions/revenuecat_webhook/`, `supabase/migrations/*_billing*` | Free trial, monthly and yearly plans through RevenueCat, restore, offline grace, a webhook with a checked signature. A fake store without keys |
| 3E-2 | 3E-1 | `lib/features/decor_packs/`, `assets/content/packs/` | Decoration packs that can be bought and restored. No ads anywhere |

## Phase 4: polish

Needs all of Phase 3. 4A to 4C run at the same time, then 4D, then 4E.

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 4A | 3 | `lib/features/onboarding/`, `lib/features/permissions/` | A first night flow. Each permission is asked for when it is needed, with a plain reason, and the app still works if it is refused |
| 4B | 3 | `lib/features/quests/`, `assets/content/quests/` | Daily quests that never reward staying up |
| 4C | 3 | `lib/features/events/`, `lib/game/events/`, `assets/content/events/` | Seasonal events by local date, with guests and decoration, working offline |
| 4D | 4A to 4C | `lib/domain/balance/`, `tool/balance/` | A simulation of 90 nights for several kinds of player, with targets checked in tests |
| 4E | 4D | `lib/game/effects/`, `lib/features/feedback/`, `assets/audio/effects/` | Original sound effects, transitions, haptics, and mute and reduced-motion support |

## Phase 5: production readiness

Needs all of Phase 4. 5A to 5F run at the same time and each fixes what it finds
in small pull requests. 5G comes last.

| Task | Needs | Owns | Finished when |
| --- | --- | --- | --- |
| 5A | 4 | `integration_test/journeys/`, `.github/` | Emulator tests for every feature in the brief, coverage gaps closed, tests split across runners if they take over 5 minutes |
| 5B | 4 | `docs/PERFORMANCE.md`, `tool/perf/` | Startup, frame time, memory, app size and overnight battery budgets, measured where an emulator can |
| 5C | 4 | `docs/PRIVACY.md`, `docs/SECURITY.md` | Data flow review, permission review, dependency audit, and answers for the Play data safety form |
| 5D | 4 | `docs/ACCESSIBILITY.md` | Screen reader, large text, contrast, target size and reduced motion checked on every screen |
| 5E | 4 | `lib/app/recovery/` | A pixel error screen, database recovery, safe mode, and tests for low storage and killed processes |
| 5F | 4 | `android/app/`, `.github/workflows/release.yml`, `docs/RELEASE.md` | Release signing from CI secrets with a clear fallback, versioning, and R8 mapping files. Nothing is published |
| 5G | 5A to 5F | `README.md`, `docs/REPORT.md` | Final report: what works, what needs a real phone, what the owner must provide |

## Known risks

| Risk | Handling |
| --- | --- |
| Google Play reviews usage access, overlay and foreground service use closely | No accessibility service, no broad package query, each permission explained in the app. 5C drafts the declarations |
| Some phone makers kill background services overnight | Recover from saved state, guide the user to battery settings, and list the real-phone checks |
| Speech model size and battery use | Smallest model that works, run after the night. The exact choice is measured in 3B-1 |
| The development container cannot run an emulator | Kotlin and APK builds work there once the Android SDK is installed. Emulator tests run in GitHub Actions |
| Many open branches must each be up to date before merging | Small pull requests, clear ownership, merged one at a time |
