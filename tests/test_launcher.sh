#!/bin/sh
# Host-side smoke test for Fire4Nix launcher selection.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
mkdir -p "$TMP/bin"
cat > "$TMP/bin/flatpak" <<'EOF'
#!/bin/sh
if [ "$1" = info ] && [ "$2" = org.chromium.Chromium ]; then exit 0; fi
if [ "$1" = run ] && [ "$2" = org.chromium.Chromium ]; then
  printf 'FAKE_FLATPAK_LAUNCH %s\n' "$3"
  exit 0
fi
exit 1
EOF
chmod +x "$TMP/bin/flatpak"
sh -n "$ROOT/scripts/fire4nix-check.sh"
sh -n "$ROOT/scripts/fire4nix-launch.sh"
PATH="$TMP/bin:$PATH" FIRE4NIX_ENGINE=auto sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output"
grep -q 'FAKE_FLATPAK_LAUNCH https://example.org' "$TMP/output"
echo "PASS: shell syntax and Chromium Flatpak selection"
