#!/usr/bin/env bash
# Prints which CI jobs a change needs, as GitHub Actions outputs:
#   app=true   anything but docs changed: analyze, test and build
#   full=true  native code, dependencies or CI changed:
#              also build the release APK and AAB and run the emulator tests
#   speech=true  something that the slow tests of the speech model depend on
#              changed. Only other plugins and the app's own tests are known not
#              to matter
#   supabase=true  the backend changed, or the part of the app that talks to it:
#              run the Supabase checks
# Main and manual runs always get everything. A run on main can stand in for
# earlier commits that were skipped, so its own change doesn't say enough.
# Usage: tool/ci_changes.sh <event name>
set -euo pipefail

event="$1"
if [[ "$event" == "push" || "$event" == "workflow_dispatch" ]]; then
  printf 'app=true\nfull=true\nspeech=true\nsupabase=true\n'
  exit
fi

# Without rename detection, a moved file lists its old path as well as its new
# one. Otherwise moving code into docs/ would skip every check.
# -z keeps Git from putting unusual names in quotes, which would hide the folder.
files="$(mktemp)"
trap 'rm -f "$files"' EXIT
git diff -z --name-only --no-renames HEAD^1 HEAD > "$files"
echo "Changed files:" >&2
tr '\0' '\n' < "$files" >&2

app=false
full=false
speech=false
supabase=false
while IFS= read -r -d '' file; do
  case "$file" in
    # The app shows it.
    docs/PRIVACY.md) app=true ;;
    # Listed as safe to skip, so an unknown new path always gets full checks.
    docs/*.md | README.md | CLAUDE.md | .github/PULL_REQUEST_TEMPLATE.md) ;;
    supabase/* | .github/workflows/supabase.yml) supabase=true ;;
    # These decide which jobs run, so a change here runs all of them.
    .github/workflows/ci.yml | tool/ci_changes.sh) app=true full=true speech=true supabase=true ;;
    assets/models/whisper/*) app=true full=true speech=true ;;
    # test/journeys/on_server.dart plays these against the real backend.
    lib/data/remote/* | lib/data/sync/* | test/journeys/on_server.dart | \
      test/support/app_harness.dart | \
      lib/features/account/* | lib/features/challenges/* | lib/features/friends/* | \
      lib/features/morning/* | lib/features/shared_inn/*) app=true supabase=true ;;
    lib/* | test/* | assets/*) app=true ;;
    packages/ni_speech/*) app=true full=true speech=true ;;
    packages/ni_*/* | integration_test/*) app=true full=true ;;
    *) app=true full=true speech=true ;;
  esac
done < "$files"

printf 'app=%s\nfull=%s\nspeech=%s\nsupabase=%s\n' \
  "$app" "$full" "$speech" "$supabase"
