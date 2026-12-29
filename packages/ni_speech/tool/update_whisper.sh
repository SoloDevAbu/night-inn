#!/usr/bin/env bash
# Copies the parts of whisper.cpp that this plugin builds into third_party/.
# They are kept in this repository, so a build never downloads code. The files
# are unchanged; make changes in android/src/main/cpp/ instead.
#
# To move to another version, change the two values below, run this, check the
# file list in android/src/main/cpp/CMakeLists.txt, and run all tests.
set -euo pipefail

VERSION=v1.9.6
COMMIT=96ec4d9823e9d0211944172da35f9f29134af990

target="$(cd "$(dirname "$0")/.." && pwd)/third_party/whisper.cpp"
source="$(mktemp -d)"
trap 'rm -rf "$source"' EXIT
git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$VERSION" \
  https://github.com/ggml-org/whisper.cpp "$source"
test "$(git -C "$source" rev-parse HEAD)" = "$COMMIT"

rm -rf "$target"
mkdir -p "$target"
cd "$source"
cpu=ggml/src/ggml-cpu
cp --parents -t "$target" -r \
  LICENSE include/whisper.h src/whisper.cpp src/whisper-arch.h src/whisper-logging.h src/aneforge \
  ggml/include/{ggml,ggml-alloc,ggml-backend,ggml-cpp,ggml-cpu,ggml-opt,gguf}.h \
  ggml/src/*.c ggml/src/*.cpp ggml/src/*.h ggml/src/ggml-version.h.in \
  "$cpu"/*.c "$cpu"/*.cpp "$cpu"/*.h \
  "$cpu"/{amx,tiled,llamafile} "$cpu"/arch/{arm,x86}
printf '%s %s\n' "$VERSION" "$COMMIT" > "$target/VERSION"
