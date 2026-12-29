# Releasing Night Inn

The [Release workflow](https://github.com/SoloDevAbu/night-inn/actions/workflows/release.yml)
builds the files for Google Play. It publishes nothing. Uploading them is always
a step that you take yourself.

## Make a release

1. Raise `version` in `pubspec.yaml`, such as `1.0.0+1`, and merge that. The part
   after `+` does not matter, because the workflow uses its own run number as
   the version code, and that always grows.
2. Wait until CI is green on `main`. The workflow refuses a commit that CI has
   not passed.
3. Open the [Release workflow](https://github.com/SoloDevAbu/night-inn/actions/workflows/release.yml),
   choose **Run workflow** on `main`, and wait about 20 minutes.
4. Use the files only if the whole run is green. Then the app was also started
   on Android 14, and on Android 16 with 16 KB memory pages.
5. Download `night-inn-<version>-<number>` from the bottom of the run. The
   `.aab` is for Google Play. The `.apk` is made from it and is for installing
   by hand.
6. In the Play Console, upload the `.aab` under **Test and release, Testing,
   Internal testing**. The first time, do [the steps below](#the-first-time-on-google-play)
   before that.

GitHub deletes the files after 90 days. Google Play keeps what you upload.

If the name ends in `test-key`, the workflow found no upload key. That build is
fine for trying the app, but don't upload it: Google Play ties the app to the
first key that it sees.

## The first time on Google Play

The names of menus in the Play Console change now and then.

1. Make a [developer account](https://play.google.com/console/signup). It costs
   a one-time fee, and Google checks your identity.
2. [Make the upload key](#make-the-upload-key-once), add the
   [app keys](#app-keys) that you have, and run the workflow.
3. In the Play Console choose **Create app**. Enter the name Night Inn and the
   language, and choose **App** and **Free**. A free app can still sell Plus and
   packs, but it can never become a paid one.
4. Under **Internal testing**, add your own email address and those of a few
   others as testers, then create a release and upload the `.aab`. The app id
   `com.solodevabu.nightinn` is final from then on. Open the test link on a phone
   and go through [DEVICE_TESTS.md](DEVICE_TESTS.md).
5. Make the subscriptions and packs, and connect RevenueCat, as
   [NEEDS_FROM_OWNER.md](NEEDS_FROM_OWNER.md) describes. Google allows that only
   once a build is uploaded.
6. Fill in the store page, and every form under **App content**. The answers are
   in [SECURITY.md](SECURITY.md) and [below](#what-google-play-asks-about).
7. A personal account made after 13 November 2023 needs a
   [closed test](https://support.google.com/googleplay/android-developer/answer/14151465)
   next: at least 12 testers who stay in it for 14 days in a row. Invite a few
   more, in case somebody leaves. Then apply for production access.
8. Create a production release from the tested build. Google reviews it before
   anyone can install it.

## Make the upload key (once)

You need `keytool`, which comes with Java. If the terminal doesn't know it, use
the one inside Android Studio by writing its full path in place of `keytool`:

- Windows, in PowerShell: `& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`
- Mac: `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"`

Without Android Studio, install Java from [Adoptium](https://adoptium.net).

1. In a terminal, make the key. Choose a long password when it asks. Keep the
   name `upload`, because the workflow looks for it.

   ```sh
   keytool -genkeypair -keystore upload.p12 -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Night Inn"
   ```

2. Save `upload.p12` and the password in a password manager. Never put them in
   the repo, an issue or a chat.
3. Copy the file as text. In PowerShell on Windows:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\upload.p12")) | Set-Clipboard
   ```

   On a Mac use `base64 -i upload.p12 | pbcopy`, and on Linux
   `base64 -w 0 upload.p12`.
4. On GitHub, open [Settings, Environments](https://github.com/SoloDevAbu/night-inn/settings/environments)
   and make an environment named `release`, or open it if it is there.
5. Under **Deployment branches and tags**, choose **Selected branches and tags**
   and add `main`. This keeps the key away from every other branch.
6. Under **Environment secrets**, add `UPLOAD_KEYSTORE_BASE64` with the text
   from step 3, and `UPLOAD_KEYSTORE_PASSWORD` with the password.

The next Release run uses the key. A wrong password or half a key stops the run.

When you create the app in the Play Console, keep Play App Signing turned on.
Google then holds the key that phones check, and yours only proves that an upload
comes from you. If you lose it, the Play Console lets you ask for a new one.
It also means that the APK from GitHub and the app from Google Play have
different signatures: uninstall one before installing the other, which erases its
data.

## App keys

The public keys of Supabase, RevenueCat, PostHog and Sentry come from the
[repository secrets](https://github.com/SoloDevAbu/night-inn/settings/secrets/actions)
`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `REVENUECAT_ANDROID_KEY`,
`POSTHOG_KEY`, `POSTHOG_HOST` and `SENTRY_DSN`. They are not really secret,
because anyone can read them in the app. A missing one turns its feature off, and
the run says which were missing.

The workflow refuses keys of the wrong kind. If you entered a secret key by
mistake, take it out of GitHub and replace it with a new one where you got it
from, because every branch could read it.

Once `SUPABASE_URL` is set, each Release run starts the app twice and leaves two
unused anonymous accounts on the server.

## How it is kept safe

- The upload key is only in the **Sign** job, which runs none of the libraries
  and plugins that the build needs. Gradle never sees it.
- The build restores no cache, so nothing from an earlier build gets in.
- `tool/release/check_app.dart` stops a build that targets an old Android
  version, asks for a permission that nobody has approved, can be debugged, or
  has libraries that need 4 KB memory pages.
- A pull request that changes the release setup rehearses all of it, with a
  test key and without the app keys.

## Crash reports

R8 shortens the names in the Kotlin code. The bundle holds the list that turns
them back, and the symbols of the native libraries, so the Play Console shows
readable reports by itself. The list is also attached to each run as
`...-r8-mapping`, for use with `retrace` from the Android command line tools.

Don't build with `--obfuscate` or `--split-debug-info`. Dart errors in Sentry
would lose the place where they happened.

## What Google Play asks about

Checked on 29 December 2026. The rules change, so look at the Play Console's
own [policy deadlines](https://support.google.com/googleplay/android-developer/table/12921780)
before each release.

| Rule | Night Inn |
| --- | --- |
| [New apps and updates must target Android 16 (API 36)](https://developer.android.com/google/play/requirements/target-sdk) since 31 August 2026 | Targets API 36, checked in each release |
| [Native libraries must work with 16 KB memory pages](https://developer.android.com/guide/practices/page-sizes). Updates that don't are refused from 1 February 2027 | All 64-bit libraries do. Checked in each release, which also starts the app on such an emulator |
| [Memory use must stay below set limits](https://support.google.com/googleplay/android-developer/answer/18852573) from 15 February 2027 | Well below on the emulator, see [PERFORMANCE.md](PERFORMANCE.md#memory). The Play Console shows the real numbers once people use the app |
| [Every foreground service must be declared](https://support.google.com/googleplay/android-developer/answer/13392821), with a video of how the user starts it | See below |

These are for the Play Console, under **App content**. Each service runs only
after the user starts it, shows a notification, and can be stopped by the user.

| What to declare | Text to use |
| --- | --- |
| Foreground service `specialUse` | The user picks apps and starts a night. Until morning, this service closes those apps with a block screen. If it were delayed or stopped, the apps would open during the night. The user can unlock them at any time |
| Foreground service `microphone` | The user turns on night recording, which is off at first. This service listens for snoring and sleep talk while the screen is off. Recordings stay on the phone. If it were delayed or stopped, the night would not be recorded |
| Foreground service `mediaPlayback` | The user starts rain or fireplace sounds to fall asleep, and they go on with the screen off. If it were stopped, the sound would stop. The wake-up alarm also uses this type to ring |
| Foreground service `systemExempted` | Rings the wake-up alarm that the user set. Android allows this type for apps with the exact alarm permission. If it were delayed, the user would wake up late |
| Full-screen intent | Shows the wake-up alarm on the lock screen with its stop and snooze buttons |
| Exact alarms (`SCHEDULE_EXACT_ALARM`), if asked | Rings the wake-up alarm at the minute that the user chose. The user grants it in the settings |
| Health apps | Sleep tracking. Reads and writes sleep in Health Connect, only after the user turns each on |

Two more permissions get a close look in the review, and the user grants both in
the phone's settings. Usage access (`PACKAGE_USAGE_STATS`) shows which app is
open and, after an emergency unlock, how long the chosen apps were used. Drawing
over other apps (`SYSTEM_ALERT_WINDOW`) shows the block screen. Name both in the
store description, and show them in the video of the blocking.
