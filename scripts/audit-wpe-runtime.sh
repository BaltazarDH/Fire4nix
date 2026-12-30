#!/bin/sh
# Static ELF audit: never executes target binaries.
set -eu
ROOT=${1:?Usage: audit-wpe-runtime.sh runtime-directory}
ROOT=$(CDPATH= cd -- "$ROOT" && pwd)
READELF=${FIRE4NIX_READELF:-readelf}
command -v "$READELF" >/dev/null
[ -f "$ROOT/bin/fire4nix-wpe" ] || { echo "Missing launcher" >&2; exit 1; }
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
find "$ROOT" -type f > "$TMP/files"
while IFS= read -r f; do
    if ! "$READELF" -h "$f" > "$TMP/header" 2>/dev/null; then continue; fi
    printf '\nELF: %s\n' "${f#"$ROOT"/}"
    if ! grep -q 'Machine:.*AArch64' "$TMP/header"; then
        echo "ERROR: wrong architecture"
        touch "$TMP/fail"
    fi
    "$READELF" -l "$f" 2>/dev/null | grep 'Requesting program interpreter' || :
    "$READELF" -d "$f" 2>/dev/null | grep -E 'NEEDED|RPATH|RUNPATH' || :
    "$READELF" --version-info "$f" 2>/dev/null | grep -oE 'GLIBC_[0-9.]+|GLIBCXX_[0-9.]+' | sort -u || :
done < "$TMP/files"
find "$ROOT" \( -name 'libEGL.so*' -o -name 'libGLES*.so*' -o -name 'libmali.so*' -o -name 'libgbm.so*' -o -name 'libdrm.so*' -o -name 'libc.so*' -o -name 'ld-linux*.so*' \) > "$TMP/conflicts"
if [ -s "$TMP/conflicts" ]; then
    echo "ERROR: bundled system/graphics libraries require explicit ABI review"
    cat "$TMP/conflicts"
    touch "$TMP/fail"
fi
[ ! -f "$TMP/fail" ] || exit 1
echo "Static audit passed; dependency closure and target ABI remain unverified."
