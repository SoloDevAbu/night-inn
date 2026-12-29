#!/usr/bin/env bash
# Runs a Gradle task for every plugin that has tests for a device, which are
# those with a folder packages/ni_*/android/src/androidTest.
# Usage: tool/plugin_device_tests.sh <assembleDebugAndroidTest | connectedDebugAndroidTest>
# Set SKIP to the name of one plugin to leave it out.
# Needs android/gradlew, which any `flutter build apk` creates.
set -euo pipefail

cd "$(dirname "$0")/../android"
tasks=()
for tests in ../packages/ni_*/android/src/androidTest/; do
  [[ -d "$tests" ]] || continue
  plugin="${tests#../packages/}"
  plugin="${plugin%%/*}"
  [[ "$plugin" != "${SKIP:-}" ]] || continue
  tasks+=(":$plugin:$1")
done
if [[ ${#tasks[@]} -eq 0 ]]; then
  echo "No plugin has tests for a device."
  exit
fi
# --continue shows the failures of every plugin, and still fails at the end.
./gradlew --console=plain --continue "${tasks[@]}"
