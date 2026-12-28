#!/usr/bin/env bash
# Writes the Dart and Kotlin messages of every plugin again, from
# packages/ni_*/pigeons/messages.dart. Run it after changing one of those.
set -euo pipefail

cd "$(dirname "$0")"
for package in ni_*/; do
  (cd "$package" && dart run pigeon --input pigeons/messages.dart)
done
# Dart files count as formatted code in CI, generated or not.
dart format ni_*/lib/src/messages.g.dart
