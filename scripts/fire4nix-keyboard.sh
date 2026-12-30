#!/bin/sh
# Optional compositor-level keyboard; no installation or privilege escalation.
set -eu
BACKEND=${FIRE4NIX_KEYBOARD_BACKEND:-wvkbd-mobintl}
case "$BACKEND" in wvkbd-mobintl|wvkbd-deskintl) ;; *) echo "Unsupported keyboard backend" >&2; exit 2;; esac
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    echo "Wayland session required" >&2
    exit 1
fi
case "$WAYLAND_DISPLAY" in
    /*) SOCKET=$WAYLAND_DISPLAY ;;
    *) SOCKET="${XDG_RUNTIME_DIR:?Missing Wayland runtime directory}/$WAYLAND_DISPLAY" ;;
esac
[ -S "$SOCKET" ] || { echo "Wayland socket unavailable" >&2; exit 1; }
command -v "$BACKEND" >/dev/null 2>&1 || {
    echo "Optional keyboard backend unavailable: $BACKEND" >&2
    exit 127
}
case "${1:-}" in
    --check) echo "Keyboard executable and socket available; compositor protocol support unverified."; exit 0 ;;
    "") exec "$BACKEND" ;;
    *) echo "Usage: fire4nix-keyboard.sh [--check]" >&2; exit 2 ;;
esac
