#!/usr/bin/env bash
# Runs every integration_test/**/*_test.dart on the connected device, each in a
# freshly installed app, but builds the app only once. `flutter test` builds it
# again for each file, which takes longer than most of the tests.
# Usage: tool/app_device_tests.sh build   makes the app, needs no device
#        tool/app_device_tests.sh run     runs the tests
set -euo pipefail

cd "$(dirname "$0")/.."
entry=build/device_tests/main.dart
apk=build/device_tests/app.apk
# The app reads the name of the test to run from this system property.
property=debug.night_inn.test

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

run() {
  local failed=()
  for test in "${tests[@]}"; do
    echo "::group::$test"
    adb shell setprop "$property" "$test"
    # Uninstalls the app afterwards, so the next test starts without its data.
    if timeout 6m flutter drive --no-pub --driver test_driver/integration_test.dart \
      --use-application-binary "$apk"; then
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
