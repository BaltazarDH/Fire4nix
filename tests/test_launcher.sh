#!/bin/sh
# Host-side tests: shell syntax, engine selection, gamepad lifecycle and opt-out.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
mkdir -p "$TMP/bin" "$TMP/native-bin"
cat > "$TMP/bin/flatpak" <<'EOF'
#!/bin/sh
if [ "$1" = --version ]; then echo 'Flatpak fake 1.0'; exit 0; fi
if [ "$1" = info ]; then
  case "$2" in org.chromium.Chromium|com.brave.Browser|org.mozilla.firefox) exit 0;; esac
fi
if [ "$1" = run ]; then
  shift
  APP_ID=""
  URL=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --filesystem=*) printf 'filesystem_grant:%s\n' "$1" >> "$FIRE4NIX_TEST_LOG" ;;
      --*) printf 'browser_flag:%s\n' "$1" >> "$FIRE4NIX_TEST_LOG" ;;
      *) if [ -z "$APP_ID" ]; then APP_ID=$1; else URL=$1; fi ;;
    esac
    shift
  done
  trap 'printf "browser_terminated\\n" >> "$FIRE4NIX_TEST_LOG"; exit 0' TERM
  printf 'FAKE_FLATPAK_LAUNCH %s %s\n' "$APP_ID" "$URL"
  printf 'browser_started:%s:%s\n' "$APP_ID" "$URL" >> "$FIRE4NIX_TEST_LOG"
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
cat > "$TMP/bin/cog" <<'EOF'
#!/bin/sh
printf 'legacy_cog_started\\n' >> "$FIRE4NIX_TEST_LOG"
exit 99
EOF
cat > "$TMP/native-bin/chromium" <<'EOF'
#!/bin/sh
printf 'native_chromium:%s\n' "$*" >> "$FIRE4NIX_TEST_LOG"
echo "FAKE_NATIVE_CHROMIUM $*"
EOF
chmod +x "$TMP/bin/flatpak" "$TMP/bin/gptokeyb" "$TMP/bin/cog" "$TMP/native-bin/chromium"
sh -n "$ROOT/scripts/fire4nix-check.sh"
sh -n "$ROOT/scripts/fire4nix-launch.sh"
sh -n "$ROOT/scripts/fire4nix-session.sh"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=chromium \
  sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output"
grep -q 'FAKE_FLATPAK_LAUNCH org.chromium.Chromium https://example.org' "$TMP/output"
grep -q "filesystem_grant:--filesystem=$ROOT:ro" "$TMP/actions"
grep -q 'browser_flag:--kiosk' "$TMP/actions"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=chromium \
  sh "$ROOT/scripts/fire4nix-session.sh" https://example.org
grep -q 'gamepad_started:-c .*fire4nix.gptk' "$TMP/actions"
grep -q 'browser_started:org.chromium.Chromium:https://example.org' "$TMP/actions"
grep -q 'browser_exited' "$TMP/actions"
grep -q 'gamepad_stopped' "$TMP/actions"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_GAMEPAD=0 FIRE4NIX_ENGINE=chromium \
  sh "$ROOT/scripts/fire4nix-session.sh" https://example.org
if grep -q 'gamepad_started' "$TMP/actions"; then
  echo "gamepad started despite FIRE4NIX_GAMEPAD=0" >&2
  exit 1
fi
grep -q 'browser_exited' "$TMP/actions"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=chromium FIRE4NIX_KIOSK=0 \
  sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output"
if grep -q 'browser_flag:--kiosk' "$TMP/actions"; then
  echo "kiosk flag present despite FIRE4NIX_KIOSK=0" >&2
  exit 1
fi
grep -q 'FAKE_FLATPAK_LAUNCH org.chromium.Chromium https://example.org' "$TMP/output"
if PATH="$TMP/bin:$PATH" FIRE4NIX_ENGINE=chromium FIRE4NIX_KIOSK=maybe \
  sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output" 2>&1; then
  echo "invalid kiosk setting was accepted" >&2
  exit 1
else
  STATUS=$?
  [ "$STATUS" -eq 2 ] || { echo "unexpected status for invalid kiosk setting: $STATUS" >&2; exit 1; }
fi
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=auto \
  sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output"
grep -q 'FAKE_FLATPAK_LAUNCH org.chromium.Chromium https://example.org' "$TMP/output"
if grep -q 'legacy_cog_started' "$TMP/actions"; then
  echo "auto mode selected legacy Cog" >&2
  exit 1
fi
: > "$TMP/actions"
PATH="$TMP/native-bin:/usr/bin:/bin" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=auto FIRE4NIX_FLATPAK_BIN=/nonexistent \
  sh "$ROOT/scripts/fire4nix-launch.sh" https://example.org > "$TMP/output"
grep -q 'FAKE_NATIVE_CHROMIUM --kiosk --no-first-run https://example.org' "$TMP/output"
grep -q 'native_chromium:--kiosk --no-first-run https://example.org' "$TMP/actions"
if PATH="$TMP/native-bin:/usr/bin:/bin" FIRE4NIX_ENGINE=chromium FIRE4NIX_FLATPAK_BIN=/nonexistent \
  sh "$ROOT/scripts/fire4nix-launch.sh" 'javascript:alert(1)' > "$TMP/output" 2>&1; then
  echo "unsupported URL scheme was accepted" >&2
  exit 1
else
  STATUS=$?
  [ "$STATUS" -eq 2 ] || { echo "unexpected status for unsupported URL: $STATUS" >&2; exit 1; }
fi
: > "$TMP/actions"
if PATH="$TMP/native-bin:/usr/bin:/bin" FIRE4NIX_ENGINE=chromium FIRE4NIX_FLATPAK_BIN=/nonexistent FIRE4NIX_START_URL='javascript:alert(1)' \
  sh "$ROOT/scripts/fire4nix-launch.sh" > "$TMP/output" 2>&1; then
  echo "unsupported configured start URL was accepted" >&2
  exit 1
else
  STATUS=$?
  [ "$STATUS" -eq 2 ] || { echo "unexpected status for configured URL: $STATUS" >&2; exit 1; }
fi
: > "$TMP/actions"
PATH="$TMP/native-bin:/usr/bin:/bin" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=auto FIRE4NIX_FLATPAK_BIN=/nonexistent FIRE4NIX_START_URL=HTTPS://example.org \
  sh "$ROOT/scripts/fire4nix-launch.sh" > "$TMP/output"
grep -q 'native_chromium:--kiosk --no-first-run HTTPS://example.org' "$TMP/actions"
: > "$TMP/actions"
PATH="$TMP/bin:$PATH" FIRE4NIX_TEST_LOG="$TMP/actions" FIRE4NIX_ENGINE=chromium \
  sh "$ROOT/scripts/fire4nix-session.sh" https://example.org &
SESSION_PID=$!
tries=0
while [ "$tries" -lt 30 ]; do
  if grep -q 'browser_started:' "$TMP/actions" 2>/dev/null; then break; fi
  sleep 0.05
  tries=$((tries + 1))
done
kill -TERM "$SESSION_PID"
wait "$SESSION_PID" 2>/dev/null || true
grep -q 'browser_terminated' "$TMP/actions"
grep -q 'gamepad_stopped' "$TMP/actions"
echo "PASS: engine fallback, URL schemes, kiosk configuration, Flatpak access, gamepad lifecycle and signal cleanup"
