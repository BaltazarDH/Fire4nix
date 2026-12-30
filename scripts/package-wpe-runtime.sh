#!/bin/sh
set -eu
APP=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ROOT=$(CDPATH= cd -- "${1:?Usage: package-wpe-runtime.sh runtime output-directory version}" && pwd)
OUT=${2:?Output directory required}
VERSION=${3:?Version required}
case "$VERSION" in *[!a-zA-Z0-9._-]*|.|..) exit 2;; esac
sh "$APP/scripts/audit-wpe-runtime.sh" "$ROOT"
mkdir -p "$OUT"
OUT=$(CDPATH= cd -- "$OUT" && pwd)
case "$OUT/" in "$ROOT/"*) echo "Output must be outside runtime" >&2; exit 2;; esac
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/runtime"
cp -a "$ROOT/." "$TMP/runtime/"
# Reject symlinks that escape the runtime and nonregular special files.
python3 - "$TMP/runtime" <<'PY'
import pathlib, sys
root = pathlib.Path(sys.argv[1]).resolve()
for p in root.rglob("*"):
    if p.is_symlink():
        if pathlib.Path(p.readlink()).is_absolute() or not p.resolve().is_relative_to(root) or not p.exists():
            raise SystemExit(f"Unsafe symlink: {p}")
    elif not (p.is_file() or p.is_dir()):
        raise SystemExit(f"Unsupported file: {p}")
PY
(
 cd "$TMP/runtime"
 printf 'version=%s\narchitecture=aarch64\n' "$VERSION" > BUILD-INFO
 rm -f SHA256SUMS
 find . -type f ! -path './SHA256SUMS' -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
 sha256sum -c SHA256SUMS
)
NAME="fire4nix-wpe-$VERSION-aarch64.tar.gz"
tar -C "$TMP" -czf "$TMP/$NAME" runtime
mv "$TMP/$NAME" "$OUT/$NAME"
(cd "$OUT" && sha256sum "$NAME" > "$NAME.sha256")
printf 'Package: %s/%s\n' "$OUT" "$NAME"
echo "Package integrity generated; target execution not validated."
