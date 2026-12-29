#!/usr/bin/env bash
# Runs every integration_test/**/*_test.dart on the connected device, each in a
# freshly installed app, but builds the app only once. `flutter test` builds it
# again for each file, which takes longer than most of the tests.
# Usage: tool/app_device_tests.sh build   makes the app, needs no device
#        tool/app_device_tests.sh run     runs the tests
set -euo pipefail

cd "$(dirname "$0")/.."
source tool/device_log.sh
app=com.solodevabu.nightinn
entry=build/device_tests/main.dart
apk=build/device_tests/app.apk
# The app reads the name of the test to run from this system property.
property=debug.night_inn.test
test_seconds="${TEST_SECONDS:-300}"

mapfile -t tests < <(cd integration_test && find . -name '*_test.dart' | sed 's|^\./||' | sort)
if [[ ${#tests[@]} -eq 0 ]]; then
  echo "No tests in integration_test." >&2
  exit 1
fi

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

# Succeeds only if the test runner in the app says at the end that all passed.
# `flutter drive` would need less code here, but it reports only what fails
# inside testWidgets, so it misses test(), tearDown and the like.
run_one() {
  adb uninstall "$app" > /dev/null 2>&1 || true
  # A new install, so the test starts without the data of the one before.
  adb install -t "$apk" || return 1
  adb shell setprop "$property" "$1" || return 1
  clear_log || return 1
  adb shell am start -n "$app/.MainActivity" || return 1

  local deadline=$((SECONDS + test_seconds)) log
  while true; do
    log="$(flutter_log)" || return 1
    if grep -E ": (All tests passed!|Some tests failed\.|All tests skipped\.)" <<< "$log" > /dev/null; then
      echo "$log"
      # An error can also arrive after its test was counted as passed.
      grep -F ": All tests passed!" <<< "$log" > /dev/null &&
        ! grep -F " [E]" <<< "$log" > /dev/null
      return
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
