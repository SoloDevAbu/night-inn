#!/usr/bin/env bash
# Prints which CI jobs a change needs, as GitHub Actions outputs:
#   app=true   anything but docs changed: analyze, test and build
#   full=true  native code, dependencies or CI changed, or this is main:
#              also build the release APK and AAB and run the emulator tests
# Usage: tool/ci_changes.sh <event name>
set -euo pipefail

event="$1"
if [[ "$event" == "workflow_dispatch" ]]; then
  printf 'app=true\nfull=true\n'
  exit
fi

files="$(git diff --name-only HEAD^1 HEAD)"
echo "Changed files:" >&2
echo "$files" >&2

app=false
full=false
while IFS= read -r file; do
  case "$file" in
    "") ;;
    # Listed as safe to skip, so an unknown new path always gets full checks.
    docs/*.md | README.md | CLAUDE.md | .github/PULL_REQUEST_TEMPLATE.md) ;;
    lib/* | test/* | assets/*) app=true ;;
    *) app=true full=true ;;
  esac
done <<< "$files"

if [[ "$event" == "push" && "$app" == true ]]; then
  full=true
fi
printf 'app=%s\nfull=%s\n' "$app" "$full"
