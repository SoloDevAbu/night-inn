#!/usr/bin/env bash
# Installs an APK on the connected device or emulator, starts the app, and fails
# if it crashes, draws nothing or doesn't stay open.
# Usage: tool/release_start_test.sh <apk>
set -euo pipefail

apk="$1"
app=com.solodevabu.nightinn
draw_seconds="${DRAW_SECONDS:-90}"
stay_seconds="${STAY_SECONDS:-15}"

fail() {
  echo "FAILED: $1"
  echo "--- Crashes"
  adb logcat -b crash -d || true
  echo "--- End of the log"
  adb logcat -d -t 300 || true
  exit 1
}

# Android lists crashes here for every process of the app, Kotlin and native.
check_crashes() {
  if adb logcat -b crash -d | grep -F "$app" > /dev/null; then
    fail "the app crashed"
  fi
}

adb install -r "$apk"
# Clearing the log sometimes fails for a moment. It has to work, because an old
# line in the log could let a broken app pass.
for attempt in 1 2 3 4 5; do
  adb logcat -b all -c && break
  ((attempt < 5)) || fail "the log could not be cleared"
  sleep 1
done
adb shell am start -n "$app/.MainActivity"

# Flutter reports this once its first frame is on the screen. Without it, the
# app can be running and still show nothing.
deadline=$((SECONDS + draw_seconds))
until adb logcat -d -s ActivityTaskManager:I | grep -F "Fully drawn $app/" > /dev/null; do
  check_crashes
  ((SECONDS < deadline)) || fail "nothing was drawn within $draw_seconds seconds"
  sleep 1
done
pid="$(adb shell pidof "$app" || true)"

# Work that starts in the background can crash a little later.
sleep "$stay_seconds"
check_crashes
[[ -n "$pid" && "$(adb shell pidof "$app" || true)" == "$pid" ]] ||
  fail "the app stopped or restarted"
adb shell dumpsys activity activities | grep -E "ResumedActivity.* $app/" > /dev/null ||
  fail "the app is no longer on the screen"
# An error in Dart leaves the app open, and Flutter writes its stack to the log,
# without the frames of its own that it hides, so the first may not be #0.
if adb logcat -d -s flutter:I | grep -E "Unhandled Exception|: #[0-9]+ +" > /dev/null; then
  fail "the app has an error that it did not handle"
fi

adb logcat -d -s ActivityTaskManager:I flutter:V | grep -E "Fully drawn $app/| flutter *:" || true
echo "The app started and stayed open."
