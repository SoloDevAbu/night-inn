#!/usr/bin/env bash
# Measures the app on the connected phone or emulator. README.md says how.
# Usage: tool/perf/run.sh <app-profile.apk> <app-release.apk> [part...]
# The parts are start, frames, memory and night. Without any, all of them run.
set -euo pipefail
source "$(dirname "$0")/../device_log.sh"

profile="$1"
release="$2"
shift 2
parts=("$@")
[[ ${#parts[@]} -gt 0 ]] || parts=(start frames memory night)
app=com.solodevabu.nightinn
starts="${STARTS:-10}"
night_seconds="${NIGHT_SECONDS:-60}"

# This fills the inn with made-up guests and deletes it at the end.
if adb shell pm path "$app" > /dev/null 2>&1; then
  echo "Night Inn is on this phone. Its inn would be lost, so uninstall it first." >&2
  exit 1
fi

scales=(window_animation_scale transition_animation_scale animator_duration_scale)
declare -A scale_before
for scale in "${scales[@]}"; do
  scale_before[$scale]="$(adb shell settings get global "$scale")"
done
clean_up() {
  for scale in "${scales[@]}"; do
    if [[ "${scale_before[$scale]}" == null ]]; then
      adb shell settings delete global "$scale" > /dev/null || true
    else
      adb shell settings put global "$scale" "${scale_before[$scale]}" || true
    fi
  done
  adb shell setprop debug.night_inn.perf '""' || true
  adb uninstall "$app" > /dev/null 2>&1 || true
}
trap clean_up EXIT
# With animations off, the app shows less motion and there is little to measure.
for scale in "${scales[@]}"; do adb shell settings put global "$scale" 1; done

fail() {
  echo "FAILED: $1"
  app_log || true
  adb logcat -b crash -d || true
  exit 1
}

app_log() { adb logcat -d -v raw -s flutter:I; }

wait_for() {
  local deadline=$((SECONDS + 180))
  until app_log | grep -F "PERF $1" > /dev/null; do
    if app_log | grep -F "PERF failed" > /dev/null; then fail "$1"; fi
    if has_crashed "$app"; then fail "the app crashed"; fi
    ((SECONDS < deadline)) || fail "waited too long for $1"
    sleep 1
  done
}

# Leaves the app first, as people do. After three starts that end otherwise, the
# app takes them for crashes and shows its recovery screen.
close_app() {
  adb shell input keyevent KEYCODE_HOME
  sleep 1
  adb shell am force-stop "$app"
}

launch() {
  close_app
  adb shell setprop debug.night_inn.perf "$1"
  clear_log || fail "the log could not be cleared"
  adb shell am start -W -n "$app/.MainActivity" > /dev/null
}

results() { app_log | grep -F 'PERF {' || true; }

# The processor time that the app has used so far, in hundredths of a second.
cpu_time() {
  local pid
  pid="$(adb shell pidof "$app")"
  # What is between brackets can hold spaces.
  adb shell cat "/proc/$pid/stat" | sed 's/.*) //' | awk '{ print $12 + $13 }'
}

# Prints the processor time used while $2 seconds pass, as a part of one core.
measure_cpu() {
  local before after
  before="$(cpu_time)"
  sleep "$2"
  after="$(cpu_time)"
  awk -v name="$1" -v ticks="$((after - before))" -v seconds="$2" \
    'BEGIN { printf "CPU {\"scene\": \"%s\", \"percentOfACore\": %.2f}\n", name, ticks / seconds }'
}

memory() {
  # The columns are those of "App Summary": Pss first.
  adb shell dumpsys meminfo "$app" | awk -v name="$1" '
    /Java Heap:/ { java = $3 }
    /Native Heap:/ { native = $3 }
    /Graphics:/ { graphics = $2 }
    /TOTAL PSS:/ { total = $3 }
    END { printf "MEMORY {\"scene\": \"%s\", \"totalMb\": %.0f, \"javaMb\": %.0f, \"nativeMb\": %.0f, \"graphicsMb\": %.0f}\n",
          name, total / 1024, java / 1024, native / 1024, graphics / 1024 }'
  echo "MEMORY {\"scene\": \"$1\", \"anonAndSwapMb\": $(counted_memory)}"
}

# What Google Play limits: anonymous memory and swap, in megabytes.
counted_memory() {
  adb shell cat "/proc/$(adb shell pidof "$app")/status" |
    awk '/^(RssAnon|VmSwap):/ { kb += $2 } END { printf "%.0f", kb / 1024 }'
}

# Reads the memory again and again until the app says that $1 has ended.
peak_memory() {
  local most=0 now
  wait_for "ready $1"
  until app_log | grep -F "PERF ended $1" > /dev/null; do
    if app_log | grep -F "PERF failed" > /dev/null; then fail "$1"; fi
    now="$(counted_memory)"
    ((now > most)) && most="$now"
    sleep 0.3
  done
  echo "MEMORY {\"scene\": \"$1\", \"mostAnonAndSwapMb\": $most}"
}

# The time from Android's order to open the app until the inn was drawn. The app
# prints when that was, by the same clock as the log.
until_inn() {
  local tapped drawn
  tapped="$(adb logcat -d -v epoch -s ActivityTaskManager:I |
    grep -F "START u0" | grep -F "$app/" | head -1 | awk '{ printf "%.0f", $1 * 1000 }')"
  drawn="$(results | sed -n 's/.*"innDrawnAt":\([0-9]*\).*/\1/p')"
  [[ -n "$tapped" && -n "$drawn" ]] || fail "the start could not be timed"
  echo "START until the inn, measuring build: $((drawn - tapped)) ms"
}

# Starts the release app again and again, after the system has forgotten it.
# "Fully drawn" is Flutter's first picture, which is the title. The inn is later.
cold_starts() {
  local i
  for ((i = 0; i < starts; i++)); do
    close_app
    clear_log
    adb shell am start -W -n "$app/.MainActivity" > /dev/null
    local deadline=$((SECONDS + 60)) line=
    until line="$(adb logcat -d -v raw -s ActivityTaskManager:I | grep -F "Fully drawn $app/")"; do
      ((SECONDS < deadline)) || fail "nothing was drawn"
      sleep 0.5
    done
    echo "START until the title, $1: $line"
    # Let it finish, or the next start is slower for no reason of its own.
    sleep 2
  done
}

for part in "${parts[@]}"; do
  adb uninstall "$app" > /dev/null 2>&1 || true
  if [[ "$part" == start ]]; then
    adb install "$release" > /dev/null
    cold_starts "new inn"
    adb uninstall "$app" > /dev/null
  fi
  adb install "$profile" > /dev/null
  launch seed
  wait_for "done seed"

  case "$part" in
    start)
      for ((i = 0; i < starts; i++)); do
        launch start
        wait_for "done start"
        results
        until_inn
      done
      # Has the same signature, so it takes over the inn.
      adb install -r "$release" > /dev/null
      cold_starts "full inn"
      ;;
    frames)
      launch frames
      wait_for "done frames"
      results
      ;;
    memory)
      launch memory
      for name in home "round 1" "round 2" "round 3"; do
        wait_for "ready $name"
        memory "$name"
      done
      peak_memory "video"
      peak_memory "speech to text"
      wait_for "done memory"
      results
      measure_cpu "home" 20
      ;;
    night)
      for permission in RECORD_AUDIO POST_NOTIFICATIONS; do
        adb shell pm grant "$app" "android.permission.$permission" || true
      done
      adb shell appops set "$app" GET_USAGE_STATS allow
      adb shell appops set "$app" SYSTEM_ALERT_WINDOW allow
      launch night
      wait_for "done night"
      results
      measure_cpu "night, screen on" 20
      memory "night"
      adb shell input keyevent KEYCODE_SLEEP
      sleep 5
      measure_cpu "night, screen off" "$night_seconds"
      services="$(adb shell dumpsys activity services "$app")"
      for service in NightRecordingService BlockingService; do
        grep -F "ServiceRecord" <<< "$services" | grep -F "$service" ||
          fail "$service does not run, so the night was not measured"
      done
      adb shell input keyevent KEYCODE_WAKEUP
      ;;
    *) fail "no part is called $part" ;;
  esac
done
