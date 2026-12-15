#!/bin/sh
# Host-side tests: shell syntax, engine selection, gamepad lifecycle and opt-out.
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
  printf 'browser_started:%s\n' "$3" >> "$FIRE4NIX_TEST_LOG"
  sleep 0.4
  printf 'browser_exited\n' >> "$FIRE4NIX_TEST_LOG"
  exit 0
fi
exit 1
EOF
cat > "$TMP/bin/gptokeyb" <<'EOF'
#!/bin/sh
printf 'gamepad_started:%s\n' "$*" >> "$FIRE4NIX_TEST_LOG"
trap 'printf "gamepad_stopped\n" >> "$FIRE4NIX_TEST_LOG"; exit 0' TERM
while :; do sleep 1; done
EOF
chmod +x "$TMP/bin/flatpak" "$TMP/bin/gptokeyb"
sh -n "$ROOT/scripts/fire4nix-check.sh"
sh -n "$ROOT/scripts/fire4nix-launch.sh"
sh -n "$ROOT/scripts/fire4nix-session.sh"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=chromium \
  sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output"
grep -q 'FAKE_FLATPAK_LAUNCH https://example.org' "$TMP/output"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=chromium \
  sh "$ROOT/scripts/fire4nix-session.sh" https://example.org
grep -q 'gamepad_started:-c .*fire4nix.gptk' "$TMP/actions"
grep -q 'browser_started:https://example.org' "$TMP/actions"
grep -q 'browser_exited' "$TMP/actions"
grep -q 'gamepad_stopped' "$TMP/actions"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_GAMEPAD=0 \
  sh "$ROOT/scripts/fire4nix-session.sh" https://example.org
if grep -q 'gamepad_started' "$TMP/actions"; then
  echo "gamepad started despite FIRE4NIX_GAMEPAD=0" >&2
  exit 1
fi
grep -q 'browser_exited' "$TMP/actions"
echo "PASS: engine selection, gamepad lifecycle and opt-out"
