#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
STORAGE="$TMP/storage"
FIXTURE="$TMP/fixture/Fire4Nix"
BIN="$TMP/bin"
ARCHIVE="$TMP/runtime.tar.gz"
BAD_ARCHIVE="$TMP/runtime-link.tar.gz"
mkdir -p "$STORAGE" "$FIXTURE/bin" "$FIXTURE/lib" "$FIXTURE/libexec" "$FIXTURE/lib/gio/modules" "$FIXTURE/ui" "$BIN"

cat > "$BIN/uname" <<'EOF'
#!/bin/sh
[ "${1:-}" = -m ] && { echo aarch64; exit 0; }
exec /usr/bin/uname "$@"
EOF
chmod 755 "$BIN/uname"

make_executable() {
  printf '#!/bin/sh\nexit 0\n' > "$1"
  chmod 755 "$1"
}

for name in fire4nix-launcher fire4nix-browser bwrap xdg-dbus-proxy; do
  make_executable "$FIXTURE/bin/$name"
done
for name in WPEWebProcess WPENetworkProcess WPEGPUProcess; do
  make_executable "$FIXTURE/libexec/$name"
done

# The installer validates the runtime's required WPE shared-library set.
# These are fixture placeholders, not binaries used for runtime execution.
printf 'fixture WPEWebKit placeholder\\n' > "$FIXTURE/lib/libWPEWebKit-2.0.so.1"
printf 'fixture WPEPlatform placeholder\\n' > "$FIXTURE/lib/libWPEPlatform-2.0.so.1"
printf 'TLS module\n' > "$FIXTURE/lib/gio/modules/libgiognutls.so"
printf '<html>Fire4Nix</html>\n' > "$FIXTURE/ui/home.html"
tar -czf "$ARCHIVE" -C "$TMP/fixture" Fire4Nix

mkdir -p "$STORAGE/Fire4Nix/config"
printf 'keep-me\n' > "$STORAGE/Fire4Nix/config/user.ini"
PATH="$BIN:$PATH" FIRE4NIX_STORAGE_ROOT="$STORAGE" \
  sh "$ROOT/deploy/fire4nix-install-runtime.sh" "$ARCHIVE" > "$TMP/install.log"
grep -q 'RUNTIME_INSTALL_OK=1' "$TMP/install.log"
grep -q 'keep-me' "$STORAGE/Fire4Nix/config/user.ini"
test -x "$STORAGE/Fire4Nix/bin/fire4nix-launcher"
test -s "$STORAGE/Fire4Nix/lib/libWPEWebKit-2.0.so.1"
test -s "$STORAGE/Fire4Nix/lib/libWPEPlatform-2.0.so.1"
test -s "$STORAGE/Fire4Nix/ui/home.html"

# A symlink in an archive must be rejected before extraction or replacement.
ln -s ../../outside "$FIXTURE/bin/archive-escape"
tar -czf "$BAD_ARCHIVE" -C "$TMP/fixture" Fire4Nix
if PATH="$BIN:$PATH" FIRE4NIX_STORAGE_ROOT="$STORAGE" \
  sh "$ROOT/deploy/fire4nix-install-runtime.sh" "$BAD_ARCHIVE" > "$TMP/bad.log" 2>&1; then
  echo "Installer accepted an archive containing a symlink." >&2
  exit 1
fi
grep -q 'links ou tipos especiais' "$TMP/bad.log"
test -s "$STORAGE/Fire4Nix/ui/home.html"
test ! -e "$TMP/outside"

# A hard link must also be rejected.
rm "$FIXTURE/bin/archive-escape"
ln "$FIXTURE/bin/fire4nix-launcher" "$FIXTURE/bin/archive-hardlink"
tar -czf "$BAD_ARCHIVE" -C "$TMP/fixture" Fire4Nix
if PATH="$BIN:$PATH" FIRE4NIX_STORAGE_ROOT="$STORAGE" \
  sh "$ROOT/deploy/fire4nix-install-runtime.sh" "$BAD_ARCHIVE" > "$TMP/hardlink.log" 2>&1; then
  echo "Installer accepted an archive containing a hard link." >&2
  exit 1
fi
grep -q 'links ou tipos especiais' "$TMP/hardlink.log"
test -s "$STORAGE/Fire4Nix/ui/home.html"

echo "PASS: runtime installer accepts regular bundles, preserves user data and rejects archive links"
