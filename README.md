# Night Inn

A cozy, haunted pixel-art sleep game for Android. You run an inn for ghosts,
vampires and other night owls. Go to bed on time and guests check in. Open a
blocked app at night and monsters wreck the place.

![The inn at night: guests asleep in the bedrooms, the innkeeper at the desk](test/game/inn/goldens/open_night.png)

- **Sleep:** bedtimes, a gentle alarm, rain and fireplace sounds, streaks,
  weekly progress and Health Connect.
- **Blocking:** the apps you choose stay closed until morning. An emergency
  unlock is always there.
- **The inn:** 64 guests with stories of their own and 18 more at six festivals,
  six areas to open and upgrade, decorations, repairs and daily quests.
- **Sleep talk:** the phone finds snoring and sleep talk by itself, and a guest
  repeats what you said, with the real recording. Recording is off until you turn
  it on, and it never leaves the phone unless you share it.
- **Friends:** visits, gifts, harmless pranks, an inn for two and weekly group
  challenges.
- **Sharing:** the morning as a vertical video or an image, and a home screen
  widget with your inn.

A bad night breaks things, but guests never die and progress is never lost.
There are no ads.

The app is not in a store yet and nobody has tested it on a real phone.
[docs/REPORT.md](docs/REPORT.md) says what works and what is still open.

## Try it on a phone

Needs Android 8 or later.

1. Sign in to GitHub and open the latest green
   [CI run on `main`](https://github.com/SoloDevAbu/night-inn/actions/workflows/ci.yml?query=branch%3Amain+is%3Asuccess).
2. Download `night-inn-android` at the bottom and unpack it.
3. Install `app-release.apk`. Uninstall an older build first, which erases its
   inn, because each build is signed with a different key.

These builds have no server and no shop, so friends, backup, AI stories and
purchases are off.

## Run it from source

You need the Flutter version named in [`pubspec.yaml`](pubspec.yaml), Java 17 or
later, and the Android SDK.

```sh
flutter pub get
flutter run
```

Two switches help while developing. A release build ignores both.

| Option | What it does |
| --- | --- |
| `--dart-define=FAKE_BACKEND=true` | Plays accounts and friends in memory. The sign-in code is 123456 |
| `--dart-define=FAKE_PLUGINS=true` | Replaces the alarm, microphone, blocking and other phone features with fakes |

A debug build has a pretend shop in which nobody pays.
[docs/RELEASE.md](docs/RELEASE.md) lists the keys of the real services and says
how to make a signed build.

## Test it

```sh
dart format . && flutter analyze
flutter test test packages/*/test
```

GitHub Actions also runs the Kotlin tests, whole journeys and the plugins on an
Android emulator, and the backend on a local Supabase. To run those yourself:

| What | How |
| --- | --- |
| The app on a connected emulator | `tool/app_device_tests.sh build && tool/app_device_tests.sh run` |
| The backend | [supabase/README.md](supabase/README.md) |
| Speed, memory and size | [tool/perf/README.md](tool/perf/README.md) |

Use an emulator or a spare phone for the device tests, because they install the
app afresh and change permissions.

## Find your way around

| Folder | What is in it |
| --- | --- |
| `lib/domain/` | The rules of the game, in plain Dart |
| `lib/data/` | The database on the phone, settings and sync |
| `lib/design/`, `lib/game/` | Pixel controls, and the inn drawn with Flame |
| `lib/features/` | One folder for each feature |
| `packages/ni_*/` | Native Android features in Kotlin, each with a Dart interface and a fake |
| `supabase/` | Database, access rules and server functions |
| `tool/` | Scripts that make the art and the sounds, and simulate the balance |

| To read | About |
| --- | --- |
| [Final report](docs/REPORT.md) | What works, what needs a phone, what is missing |
| [Owner's list](docs/NEEDS_FROM_OWNER.md) | Accounts, keys and forms, in order |
| [Phone checks](docs/DEVICE_TESTS.md) | Steps for everything that needs a real phone |
| [Coding rules](docs/CODING_RULES.md) and [plan](docs/PLAN.md) | How the code is built, and the history of the tasks |
| [Privacy policy](docs/PRIVACY.md) and [security review](docs/SECURITY.md) | What is kept and sent, and how it is protected |
| [Accessibility](docs/ACCESSIBILITY.md) and [performance](docs/PERFORMANCE.md) | Rules, budgets and measurements |

## Licenses

The code, art, sounds and texts of Night Inn have no open-source license. You can
read them here, but all rights are reserved.

Fonts, AI models and libraries by others keep their own licenses.
[docs/ASSET_LICENSES.md](docs/ASSET_LICENSES.md) lists every asset with its
source, and the app shows the licenses under Settings.
