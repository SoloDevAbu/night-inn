# Measuring performance

What was measured, and the budgets, are in [docs/PERFORMANCE.md](../../docs/PERFORMANCE.md).

## On an emulator in GitHub

Start the workflow "Performance" by hand. The lines that begin with `START`,
`PERF`, `CPU`, `MEMORY` and `DETECTOR` in the log of each "Measure" job are the
results. The computers there differ from run to run, so compare two versions of
the app only within a few runs of each, and never with a phone.

## On a phone

This counts more than any emulator. It needs `adb` and a phone **without Night
Inn**, because the script fills an inn with made-up guests and deletes the app
at the end. It refuses to run if the app is there.

```sh
flutter build apk --release --target-platform android-arm64
flutter build apk --profile --target-platform android-arm64 \
  --target tool/perf/device_app.dart
cd build/app/outputs/flutter-apk
../../../../tool/perf/run.sh app-profile.apk app-release.apk
```

Keep the phone unplugged from fast chargers and cool, and do not touch it. Name
one or more parts at the end to run only those:

| Part | What it does |
| --- | --- |
| `start` | Starts the release app 10 times with a new inn and 10 times with a full one, and times what the full inn waits for |
| `frames` | Home, dragging the inn, opening screens, scrolling the guest book |
| `memory` | Opens every screen three times, reads the memory after each round, and then the processor time of the home screen |
| `night` | Opens the inn with blocking and recording on, then turns the display off |

## Download size

```sh
flutter build appbundle --release
BUNDLETOOL=bundletool-all.jar tool/perf/size.sh \
  build/app/outputs/bundle/release/app-release.aab
```

[bundletool](https://github.com/google/bundletool/releases) works out what
Google Play would send to a phone.
