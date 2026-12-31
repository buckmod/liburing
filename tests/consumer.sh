#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
compiler=${1:-clang}
root=$PWD
work=$(mktemp -d)
cleanup() {
    (cd "$work" && "$root/buck2" kill) >/dev/null 2>&1 || true
    rm -rf "$work"
}
trap cleanup EXIT

mkdir -p "$work/vendor/port"
tar --exclude=.git --exclude=buck-out --exclude=.buckconfig.local -cf - . |
    tar -xf - -C "$work/vendor/port"
cp -r .buckconfig .buckconfig.d compilers.bzl toolchains tests/consumer.cc "$work/"
cd "$work"
cat > MODULE.bzl <<'MODULE'
module(
    "consumer",
    deps = {"dep": local("vendor/port", package = "buckmod/liburing")},
    dev_deps = {"cxx_rules": "buckmod/rules_cpp_toolchain@0.2.1"},
)
MODULE
cat > BUCK <<'BUCK'
[
    cxx_test(
        name = style,
        srcs = ["consumer.cc"],
        deps = ["dep//:uring"],
        link_style = style,
    )
    for style in ["static", "shared"]
]
BUCK
"$root/buck2" mod resolve
"$root/buck2" mod check
"$root/buck2" mod inspect dep --targets > targets
diff -u - targets <<'TARGETS'
dep//:uring
TARGETS
args=(-c "cxx.compiler=$compiler" -j "${JOBS:-8}")
"$root/buck2" test //:static //:shared "${args[@]}"
# Check the library itself. The C++ probe has its own runtime dependencies.
so=$("$root/buck2" build 'buckmod.liburing//:uring[shared]' \
    --target-platforms prelude//platforms:default "${args[@]}" --show-output | awk '{print $2}')
readelf -d "$so" > liburing.elf
grep -F 'Library soname: [liburing.so.2]' liburing.elf
if grep -E 'NEEDED.*lib(std)?c\+\+' liburing.elf; then
    echo "Unexpected C++ runtime dependency in liburing" >&2
    exit 1
fi
for style in static shared; do
    exe=$("$root/buck2" build "//:$style" "${args[@]}" --show-output | awk '{print $2}')
    readelf -d "$exe" > "$style.elf"
    if [[ $style == shared ]]; then
        grep -F 'Shared library: [liburing.so.2]' "$style.elf"
    elif grep -F 'Shared library: [liburing.so' "$style.elf"; then
        echo "Unexpected shared liburing in static consumer" >&2
        exit 1
    fi
done
