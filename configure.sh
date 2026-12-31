#!/usr/bin/env bash
set -euo pipefail
src=$(realpath "$1")
out=$(realpath "$2")
CC=$(realpath -s "$(command -v "$3")")
CXX=$(realpath -s "$(command -v "$4")")
export CC CXX
shift 4

cd "$BUCK_SCRATCH_PATH"
CFLAGS="$*" sh "$src/configure" --use-libc
mkdir -p "$out/private"
cp config-host.h "$out/private/"
cp -R "$src/src/include" "$out/"
cp src/include/liburing/*.h "$out/include/liburing/"
