#!/usr/bin/env bash
# Prints how much a phone downloads from Google Play, for each kind of
# processor, and what is biggest in the bundle.
# Usage: BUNDLETOOL=<bundletool-all.jar> tool/perf/size.sh <app-release.aab>
# AAPT2 can name the tool of that name in the Android SDK, if bundletool's own
# does not run.
set -euo pipefail

aab="$1"
folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
bundletool() {
  java -cp "$BUNDLETOOL" com.android.tools.build.bundletool.BundleToolMain "$@"
}

# Signing changes the size by almost nothing, and bundletool makes a key.
bundletool build-apks --bundle="$aab" --output="$folder/app.apks" \
  ${AAPT2:+--aapt2="$AAPT2"} > /dev/null
echo "Download in bytes, smallest and largest phone:"
bundletool get-size total --apks="$folder/app.apks" --dimensions=ABI
echo
echo "Biggest files, compressed size in bytes:"
# Debug symbols stay with Google Play, and no phone downloads them.
unzip -v "$aab" | awk '$1 ~ /^[0-9]+$/ && $8 !~ /^BUNDLE-METADATA/ { print $3, $8 }' |
  sort -rn | awk 'NR <= 25'
