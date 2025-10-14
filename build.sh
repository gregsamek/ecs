#!/usr/bin/env bash
set -euo pipefail

mkdir -p build obj

# Where the xcframeworks live
DEPS_DIR="$(pwd)/external"

# Determine parallelism
if command -v nproc >/dev/null 2>&1; then
  JOBS=$(nproc)
elif command -v sysctl >/dev/null 2>&1; then
  JOBS=$(sysctl -n hw.ncpu)
else
  JOBS=2
fi

# Compile all C sources in parallel using xargs correctly
export LC_ALL=C
find src -name "*.c" -print0 | xargs -0 -P "$JOBS" -I {} sh -c '
  src="$1"; shift
  obj="obj/${src##*/}"; obj="${obj%.c}.o"
  echo "Compiling $src -> $obj"
  clang -c "$src" -o "$obj" "$@" \
    -fcolor-diagnostics -fansi-escape-codes -g -O0 -fno-omit-frame-pointer
' _ {}

echo "Linking..."
clang obj/*.o -o "build/main" -g

codesign --force --sign - --timestamp=none "build/main"

dsymutil "build/main"
rm -rf obj