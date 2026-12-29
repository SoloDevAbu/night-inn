# Coding rules

## Structure

| Folder | Holds | May import |
| --- | --- | --- |
| `lib/domain/` | Models and game rules in pure Dart | nothing else, apart from the short list in `test/architecture_test.dart` |
| `lib/design/` | Pixel-art UI kit | nothing else |
| `lib/data/` | Drift database, repositories, sync | `domain` |
| `lib/game/` | Flame scenes | `domain`, `design` |
| `lib/features/<name>/` | One feature: screens, providers | the four above |
| `lib/app/` | Startup, routes, dependency wiring | everything |
| `packages/ni_<name>/` | One native plugin: Dart interface, fake, Kotlin | not the app |

- Features may import another feature only through its public file,
  `lib/features/<name>/<name>.dart`. `test/architecture_test.dart` enforces all
  of the `lib/` rules above.
- Only features and `lib/app/` may use the native plugins.
- Shared providers are in `lib/data/providers.dart` (clock, database,
  repositories), `lib/data/settings/setting_provider.dart` (saved choices) and
  `lib/features/native/native.dart` (plugins). A feature declares its own.
- Native code lives in its own plugin package with its own manifest. Android
  merges the manifests, so parallel tasks never edit the same one.
- Every native feature sits behind a Dart interface with a fake. Swift can then
  be added later without touching the app.

## Adding a feature to the app

The public file of a feature exports what the app needs, and
`lib/app/registry.dart` gets one line in each list that applies. For an alarm:

```dart
// lib/features/alarm/alarm.dart exports these.
final alarmRoute = GoRoute(
  path: 'alarm', // Opened with context.push('/alarm').
  builder: (_, _) => const AlarmScreen(),
);

final alarmItem = SettingsItem(
  section: SettingsSection.sleep,
  builder: (context) => PixelListRow(
    title: AlarmStrings.title,
    trailing: const PixelIcon(PixelGlyph.right),
    onTap: () => context.push('/alarm'),
  ),
);

final NotifierProvider<SettingNotifier<bool>, bool> alarmSnoozeProvider =
    settingProvider('alarm.snooze', true);
```

- `homeActions` adds a button to the home screen. `startupProviders` keeps a
  provider running from the start, for work that no screen triggers. It opens a
  screen with `ref.read(routerProvider).go('/alarm')`.
- Controls from `lib/design/` answer a touch with a sound and a tick by
  themselves. For something that worked out, such as a repair, call
  `ref.read(feedbackProvider).play(GameCue.repair)`. It stays silent at night,
  during an alarm and while recording, so never play a sound any other way.
- Every screen is a `PixelScreen`, which brings the title and back button.
- Widget tests use `test/support/app_harness.dart`, which runs the whole app on
  an empty database and fake plugins. Give it only the `routes` under test when
  taking images, so that other features do not change them.
- `flutter run --dart-define=FAKE_PLUGINS=true` runs the app on fake plugins.

## Code

- `flutter analyze` must report nothing. An ignore comment needs a reason.
- Take time from an injected clock and randomness from an injected seed. Never
  call `DateTime.now()` or `Random()` inside rules or widgets.
- Store instants in UTC. Keep bedtime and wake time as local wall-clock times,
  and test them across midnight, time zone changes and daylight saving.
- State lives in Riverpod providers. Widgets show state and send intents.
- Expected failures are part of a function's return type. Never swallow an
  exception silently.
- Comments say why. No commented-out code and no TODOs in finished work.
- Text the user reads is kept together per feature, so it can be translated.

## Pixel art

- Draw in whole art pixels through `PixelCanvas`, with colors from
  `NightPalette`. No blur, no anti-aliasing, no smooth scaling.
- Respect the system's reduced-motion setting, and pause animation and timers
  when the app is hidden.
- Touch targets are at least 48 dp. Body text has a contrast of at least 4.5:1.
  Every image that carries meaning has a semantic label. `ACCESSIBILITY.md` has
  the other rules, and the tests check them on every screen.

## Privacy and security

- Recording is off until the user turns it on. Audio and transcripts stay in the
  app's private storage and can be deleted at any time.
- Never pass audio, transcripts, or the names of blocked or installed apps to
  Supabase, PostHog, Sentry, RevenueCat or a log.
- Analytics uses a fixed list of event names and fields. Free text is banned.
  A feature calls `ref.read(telemetryProvider).track(...)` with an event from
  `lib/data/telemetry/analytics_event.dart`. Nothing else may use PostHog or
  Sentry. Uncaught errors are reported by themselves, without their message.
- The morning story request holds sleep stats only.
- Every Supabase table has row level security and tests for access that must be
  denied. The service role key exists only inside Edge Functions.
- Secrets never enter the repo. Public client keys come from `--dart-define`,
  and the app must run on fakes without them.

## Game promises

- Guests never die, and progress is never fully lost.
- Emergency unlock always works, in every state, even offline or if the game
  itself has crashed.

## Tests and pull requests

- Rules get unit tests, screens get widget tests, and native or whole-app flows
  get emulator tests in `integration_test/`. CI builds one app for all of them
  and runs each file in a fresh install, with `tool/app_device_tests.sh`, split
  over two emulators.
- Whole journeys of a player are in `integration_test/journeys/` on the emulator
  and in `test/journeys/` without one. `Device` in `device.dart` does what only
  adb can: allow a permission, open another app, or tap in one.
- `test/journeys/on_server.dart` runs two apps against a real local Supabase.
  Normal test runs leave it out; CI runs it when the server or the app's side of
  it changes. Its first lines say how to run it.
- What only Kotlin can test, such as a service that needs special permissions,
  goes in the plugin's `android/src/androidTest/`. CI runs that folder on the
  emulator. `ni_blocking` shows the setup in `build.gradle.kts` and how a test
  turns on a permission.
- CI starts the release app on the emulator with `tool/release_start_test.sh`,
  because R8 can remove code that only the release app then misses.
- Never skip, weaken or delete a test to get a green build.
- One task per branch and pull request. Keep it small enough to review in one
  sitting, and squash when merging.
- A thread that did not write the pull request reviews it for bugs, security,
  privacy, performance and missing tests. Fix each finding or explain in the
  pull request why it is wrong, then have it reviewed again.
- Merge only when the review is clean on the latest commit, `CI OK` is green and the branch is up to
  date with `main`. If `main` breaks, fixing it comes first.
- After merging, look at the CI run on `main`. A cancelled one is fine only if a
  newer commit on `main` has a run. If the newest commit has none, start CI by
  hand on `main`.
- Every CI job must be in the `needs` of `ci-ok` in `ci.yml`, because `CI OK` is
  the only check that merging requires.
- Pin GitHub Actions to a commit, and give workflows the least access they need.
- Anything that needs a real phone goes in `DEVICE_TESTS.md`. Never say that a
  device test passed unless someone ran it.
