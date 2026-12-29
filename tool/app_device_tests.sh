#!/usr/bin/env bash
# Runs every integration_test/**/*_test.dart on the connected device, each in a
# freshly installed app, but builds the app only once. `flutter test` builds it
# again for each file, which takes longer than most of the tests.
# Usage: tool/app_device_tests.sh build   makes the app, needs no device
#        tool/app_device_tests.sh run     runs the tests
# SHARD=2/3 takes the second of three parts of the tests, for both commands.
#
# A test can ask for what only adb can do, such as giving a permission, through
# integration_test/journeys/device.dart. The answers are further down.
set -euo pipefail

cd "$(dirname "$0")/.."
source tool/device_log.sh
app=com.solodevabu.nightinn
entry=build/device_tests/main.dart
apk=build/device_tests/app.apk
# The app reads the name of the test to run from this system property.
property=debug.night_inn.test
answers=debug.night_inn.answer
test_seconds="${TEST_SECONDS:-300}"

mapfile -t tests < <(cd integration_test && find . -name '*_test.dart' | sed 's|^\./||' | sort)
if [[ ${#tests[@]} -eq 0 ]]; then
  echo "No tests in integration_test." >&2
  exit 1
fi

# Every test is in exactly one part, so new ones need no list.
shard="${SHARD:-1/1}"
if [[ ! "$shard" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] ||
  ((BASH_REMATCH[1] > BASH_REMATCH[2] || BASH_REMATCH[2] > ${#tests[@]})); then
  echo "SHARD is $shard, but there are ${#tests[@]} test files." >&2
  exit 2
fi
part=()
for ((i = BASH_REMATCH[1] - 1; i < ${#tests[@]}; i += BASH_REMATCH[2])); do
  part+=("${tests[i]}")
done
tests=("${part[@]}")

build() {
  mkdir -p "$(dirname "$entry")"
  {
    echo "import 'dart:io';"
    for i in "${!tests[@]}"; do
      echo "import '../../integration_test/${tests[i]}' as test$i;"
    done
    echo "void main() {"
    echo "  final name = Process.runSync('getprop', ['$property']).stdout as String;"
    echo "  switch (name.trim()) {"
    for i in "${!tests[@]}"; do
      echo "    case '${tests[i]}': test$i.main();"
    done
    echo "    default: throw StateError('No test is called \"\$name\".');"
    echo "  }"
    echo "}"
  } > "$entry"
  flutter build apk --debug --target-platform android-x64 --target "$entry"
  # The next build of the app would replace it.
  cp build/app/outputs/flutter-apk/app-debug.apk "$apk"
}

flutter_log() {
  adb logcat -d -v brief -s flutter:I
}

# Taps the button with the text $1, in whichever app or window is in front.
tap() {
  local deadline=$((SECONDS + 30)) bounds
  while ((SECONDS < deadline)); do
    # It fails while the screen is still moving.
    bounds="$(adb exec-out uiautomator dump /dev/tty 2> /dev/null | tr '>' '\n' |
      grep -F "text=\"$1\"" | grep -oE 'bounds="[^"]+"' | head -n 1)" || true
    if [[ "$bounds" =~ \[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\] ]]; then
      adb shell input tap \
        $(((BASH_REMATCH[1] + BASH_REMATCH[3]) / 2)) \
        $(((BASH_REMATCH[2] + BASH_REMATCH[4]) / 2))
      return
    fi
    sleep 0.5
  done
  echo "There is no \"$1\" to tap."
  return 1
}

# Does what a test asked for in the log, and tells it how that went.
answer() {
  local number="$1" verb="$2" what="$3" result=ok
  echo "For the test: $verb $what"
  case "$verb" in
    shell) adb shell "$what" || result=failed ;;
    tap) tap "$what" || result=failed ;;
    *) result=failed ;;
  esac
  adb shell setprop "$answers" "$number-$result"
}

# Succeeds only if the test runner in the app says at the end that all passed.
# `flutter drive` would need less code here, but it reports only what fails
# inside testWidgets, so it misses test(), tearDown and the like.
run_one() {
  adb uninstall "$app" > /dev/null 2>&1 || true
  # A new install, so the test starts without the data of the one before.
  adb install -t "$apk" || return 1
  adb shell setprop "$property" "$1" || return 1
  adb shell setprop "$answers" none || return 1
  clear_log || return 1
  adb shell am start -n "$app/.MainActivity" || return 1

  local deadline=$((SECONDS + test_seconds)) log answered=0 request
  while true; do
    log="$(flutter_log)" || return 1
    if grep -E ": (All tests passed!|Some tests failed\.|All tests skipped\.)" <<< "$log" > /dev/null; then
      echo "$log"
      # An error can also arrive after its test was counted as passed.
      grep -F ": All tests passed!" <<< "$log" > /dev/null &&
        ! grep -F " [E]" <<< "$log" > /dev/null
      return
    fi
    # Such as ": DEVICE 1 shell input keyevent KEYCODE_HOME".
    request="$(grep -oE ": DEVICE $((answered + 1)) .*" <<< "$log" | head -n 1 | tr -d '\r')" || true
    if [[ "$request" =~ ^:\ DEVICE\ ([0-9]+)\ ([a-z]+)\ (.*)$ ]]; then
      answer "${BASH_REMATCH[@]:1:3}" || return 1
      answered=$((answered + 1))
      continue
    fi
    if has_crashed "$app"; then
      echo "$log"
      echo "The app crashed."
      adb logcat -b crash -d
      return 1
    fi
    if ((SECONDS >= deadline)); then
      echo "$log"
      echo "No result after $test_seconds seconds."
      return 1
    fi
    sleep 1
  done
}

run() {
  local failed=() test
  for test in "${tests[@]}"; do
    echo "::group::$test"
    if run_one "$test"; then
      echo "::endgroup::"
      echo "Passed: $test"
    else
      echo "::endgroup::"
      echo "FAILED: $test"
      failed+=("$test")
    fi
  done
  echo "${#tests[@]} test files, ${#failed[@]} failed. ${failed[*]}"
  [[ ${#failed[@]} -eq 0 ]]
}

case "${1:-}" in
  build) build ;;
  run) run ;;
  *) echo "Usage: $0 <build | run>" >&2; exit 2 ;;
esac
