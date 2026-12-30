#!/bin/sh
set -eu
APP=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
mkdir -p "$APP/runtimes"
LOCK="$APP/runtimes/.install-lock"
mkdir "$LOCK" || { echo "Installation locked" >&2; exit 1; }
TMP=""
trap '[ -z "$TMP" ] || rm -rf "$TMP"; rmdir "$LOCK"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
if [ "${1:-}" = --rollback ]; then
    [ -L "$APP/runtime-previous" ] || exit 1
    PREV=$(readlink "$APP/runtime-previous")
    case "$PREV" in runtimes/*) ;; *) exit 1;; esac
    [ -x "$APP/$PREV/bin/fire4nix-wpe" ] || exit 1
    ln -s "$PREV" "$LOCK/current"
    mv -Tf "$LOCK/current" "$APP/runtime"
    exit 0
fi
PACKAGE=${1:?Usage: install-wpe-runtime.sh package trusted-sha256}
EXPECTED=${2:?Trusted SHA256 required}
ACTUAL=$(sha256sum "$PACKAGE" | cut -d ' ' -f1)
[ "$ACTUAL" = "$EXPECTED" ] || { echo "Checksum mismatch" >&2; exit 1; }
TMP=$(mktemp -d "$APP/runtimes/.stage.XXXXXX")
# Python 3.12+ safe tar extraction required; fail closed otherwise.
python3 - "$PACKAGE" "$TMP" <<'PY'
import tarfile, sys
with tarfile.open(sys.argv[1], "r:gz") as t:
    t.extractall(sys.argv[2], filter="data")
PY
[ -x "$TMP/runtime/bin/fire4nix-wpe" ]
(cd "$TMP/runtime" && sha256sum -c SHA256SUMS)
[ "$(uname -m)" = aarch64 ] || { echo "Wrong target architecture" >&2; exit 1; }
DEST="runtimes/$ACTUAL"
[ ! -e "$APP/$DEST" ] || { echo "Runtime already staged" >&2; exit 1; }
[ ! -e "$APP/runtime" ] || [ -L "$APP/runtime" ] || { echo "Existing unmanaged runtime; refusing overwrite" >&2; exit 1; }
mv "$TMP/runtime" "$APP/$DEST"
if [ -L "$APP/runtime" ]; then
    ln -s "$(readlink "$APP/runtime")" "$LOCK/previous"
    mv -Tf "$LOCK/previous" "$APP/runtime-previous"
fi
ln -s "$DEST" "$LOCK/current"
mv -Tf "$LOCK/current" "$APP/runtime"
echo "Runtime installed; physical smoke test required. Use --rollback to restore previous version."
