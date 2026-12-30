#!/bin/sh
# Host-only: no WPE, Wayland display or input hardware required.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
"${CC:-cc}" -std=c11 -Wall -Wextra -Werror "$ROOT/tests/test_keyboard_navigation.c" -o "$TMP/nav"
"${CC:-cc}" -std=c11 -Wall -Wextra -Werror "$ROOT/tests/test_keyboard_core.c" -o "$TMP/core"
"$TMP/nav"
"$TMP/core"
mkdir "$TMP/bin"
cat > "$TMP/bin/pgrep" <<'EOF'
#!/bin/sh
exit "${PGR_STATUS:-1}"
EOF
chmod +x "$TMP/bin/pgrep"
reject() {
    expected=$1; shift
    status=0
    env PATH="$TMP/bin:$PATH" FIRE4NIX_NATIVE_KEYBOARD_DEVICE=/dev/input/event3 "$@" \
        sh "$ROOT/scripts/fire4nix-session.sh" https://example.org > "$TMP/out" 2>&1 || status=$?
    test "$status" = 2
    grep -q "$expected" "$TMP/out"
}
reject 'explicit wpe-portable' FIRE4NIX_ENGINE=chromium FIRE4NIX_GAMEPAD=0
reject 'FIRE4NIX_GAMEPAD=0' FIRE4NIX_ENGINE=wpe-portable FIRE4NIX_GAMEPAD=auto
reject 'already active' FIRE4NIX_ENGINE=wpe-portable FIRE4NIX_GAMEPAD=0 PGR_STATUS=0
reject 'cannot verify' FIRE4NIX_ENGINE=wpe-portable FIRE4NIX_GAMEPAD=0 PGR_STATUS=2
# Diagnostics do not activate native input or start any browser.
env PATH="$TMP/bin:$PATH" FIRE4NIX_NATIVE_KEYBOARD_DEVICE=/dev/input/event3 \
    sh "$ROOT/scripts/fire4nix-session.sh" --help > "$TMP/out"
grep -q 'Uso:' "$TMP/out"
echo "PASS native-route conflict and diagnostic guards"
