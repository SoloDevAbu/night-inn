#!/usr/bin/env bash
# Writes the generated database code again: the Drift code, the exported schema
# of the current version, and the schemas that the upgrade tests use. Run it
# after changing a table. See lib/data/db/README.md.
set -euo pipefail

cd "$(dirname "$0")/.."
schemas=lib/data/db/schemas/app
test_schemas=test/data/db/app/generated

dart run build_runner build
dart run drift_dev make-migrations
# With classes for the rows, so that upgrade tests can fill an old database.
dart run drift_dev schema generate --data-classes --companions \
  "$schemas" "$test_schemas"
# Dart files count as formatted code in CI, generated or not.
dart format lib/data test/data
