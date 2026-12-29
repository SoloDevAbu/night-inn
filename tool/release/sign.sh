#!/usr/bin/env bash
# Signs a release build with the upload key, and says with which key in
# <out>/signed.md. Without a key it makes one that lasts for this run only, so
# the files can be tried out, and puts "test-key" in their names.
# Usage: UPLOAD_KEYSTORE_BASE64=... UPLOAD_KEYSTORE_PASSWORD=... \
#          tool/release/sign.sh <aab> <apk> <out> <name>
set -euo pipefail

aab="$1" apk="$2" out="$3" name="$4"
export UPLOAD_KEYSTORE_PASSWORD="${UPLOAD_KEYSTORE_PASSWORD:-}"
keystore_text="${UPLOAD_KEYSTORE_BASE64:-}"
unset UPLOAD_KEYSTORE_BASE64
alias=upload

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
keystore="$work/upload.p12"

if [[ -z "$keystore_text" && -z "$UPLOAD_KEYSTORE_PASSWORD" ]]; then
  name="$name-test-key"
  UPLOAD_KEYSTORE_PASSWORD="$(head -c 24 /dev/urandom | base64)"
  keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -alias "$alias" \
    -storepass:env UPLOAD_KEYSTORE_PASSWORD -keyalg RSA -keysize 2048 \
    -validity 30 -dname "CN=Night Inn TEST KEY not for the store" 2> /dev/null
  key="a key made for this run only. **Not for the store.**"
elif [[ -z "$keystore_text" ]]; then
  fail "UPLOAD_KEYSTORE_PASSWORD is set, but UPLOAD_KEYSTORE_BASE64 is not"
elif [[ -z "$UPLOAD_KEYSTORE_PASSWORD" ]]; then
  fail "UPLOAD_KEYSTORE_BASE64 is set, but UPLOAD_KEYSTORE_PASSWORD is not"
else
  base64 --decode <<< "$keystore_text" > "$keystore" 2> /dev/null ||
    fail "UPLOAD_KEYSTORE_BASE64 is not a file in base64"
  keytool -list -keystore "$keystore" -storepass:env UPLOAD_KEYSTORE_PASSWORD \
    > /dev/null 2>&1 ||
    fail "the keystore does not open. Is UPLOAD_KEYSTORE_PASSWORD right?"
  keytool -list -keystore "$keystore" -storepass:env UPLOAD_KEYSTORE_PASSWORD \
    -alias "$alias" > /dev/null 2>&1 ||
    fail "the keystore has no key named $alias"
  key="the upload key"
fi

mkdir -p "$out"
signed_aab="$out/$name.aab"
signed_apk="$out/$name.apk"
build_tools="$(printf '%s\n' "$ANDROID_HOME"/build-tools/*/ |
  grep -E '/[0-9.]+/$' | sort -V | tail -n 1)"

# Gradle signed the bundle with its debug key. A second signature would not
# replace that one.
cp "$aab" "$work/app.aab"
zip -q -d "$work/app.aab" 'META-INF/ANDROIDD.*' META-INF/MANIFEST.MF
jarsigner -keystore "$keystore" \
  -storepass:env UPLOAD_KEYSTORE_PASSWORD \
  -signedjar "$signed_aab" "$work/app.aab" "$alias" > /dev/null
"${build_tools}apksigner" sign --ks "$keystore" --ks-key-alias "$alias" \
  --ks-pass env:UPLOAD_KEYSTORE_PASSWORD --v4-signing-enabled false \
  --out "$signed_apk" "$apk"

# Check the results, not only that the tools reported no error.
fingerprint() { grep -m 1 'SHA256:' | tr -d ' :\t' | sed 's/SHA256//' | tr 'A-F' 'a-f'; }
expected="$(keytool -list -v -keystore "$keystore" -alias "$alias" \
  -storepass:env UPLOAD_KEYSTORE_PASSWORD 2> /dev/null | fingerprint)"
jarsigner -verify "$signed_aab" | grep -F "jar verified." > /dev/null ||
  fail "the bundle is not signed"
[[ "$(keytool -printcert -jarfile "$signed_aab" 2> /dev/null | fingerprint)" == "$expected" ]] ||
  fail "the bundle is signed with another key"
certificates="$("${build_tools}apksigner" verify --print-certs "$signed_apk")" ||
  fail "the APK is not signed"
grep -F "certificate SHA-256 digest: $expected" <<< "$certificates" > /dev/null ||
  fail "the APK is signed with another key"
# Signing must keep the libraries where phones with 16 KB pages need them.
"${build_tools}zipalign" -c -P 16 4 "$signed_apk" ||
  fail "the libraries in the APK are not aligned to 16 KB"

cat > "$out/signed.md" <<END
### $name

Signed with $key

SHA-256 of the certificate: \`$expected\`
END
cat "$out/signed.md"
