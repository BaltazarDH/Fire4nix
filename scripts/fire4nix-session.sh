#!/bin/sh
# Starts the optional ROCKNIX gamepad-to-keyboard bridge for one browser session.
set -u
APP_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
GAMEPAD_PID=""
BROWSER_PID=""

stop_browser() {
  [ -n "$BROWSER_PID" ] || return 0
  if kill -0 "$BROWSER_PID" 2>/dev/null; then
    kill "$BROWSER_PID" 2>/dev/null || true
  fi
  wait "$BROWSER_PID" 2>/dev/null || true
  BROWSER_PID=""
}
stop_gamepad() {
  [ -n "$GAMEPAD_PID" ] || return 0
  if kill -0 "$GAMEPAD_PID" 2>/dev/null; then
    kill "$GAMEPAD_PID" 2>/dev/null || true
  fi
  wait "$GAMEPAD_PID" 2>/dev/null || true
  GAMEPAD_PID=""
}
finish() {
  code=$?
  trap - 0
  stop_browser
  stop_gamepad
  exit "$code"
}
trap finish 0
trap 'exit 130' INT
trap 'exit 143' TERM

# Diagnostic/list operations must not create input helpers.
case "${1:-}" in
  --list|--check|--help|-h) exec sh "$APP_DIR/scripts/fire4nix-launch.sh" "$@" ;;
esac

if [ "${FIRE4NIX_GAMEPAD:-auto}" != 0 ]; then
  case "${FIRE4NIX_CONTROL_MODE:-focus}" in
    focus) DEFAULT_PROFILE="$APP_DIR/input/fire4nix.gptk" ;;
    cursor) DEFAULT_PROFILE="$APP_DIR/input/fire4nix-digital.gptk" ;;
    *) echo "Fire4Nix: invalid control mode (focus|cursor)" >&2; exit 2 ;;
  esac
  PROFILE="${FIRE4NIX_GAMEPAD_PROFILE:-$DEFAULT_PROFILE}"
  KEYBIN="${FIRE4NIX_GPTOKEYB:-}"
  if [ -z "$KEYBIN" ]; then KEYBIN=$(command -v gptokeyb 2>/dev/null || true); fi
  if [ -z "$KEYBIN" ]; then
    for candidate in /usr/bin/gptokeyb /usr/local/bin/gptokeyb /usr/sbin/gptokeyb; do
      if [ -x "$candidate" ]; then KEYBIN=$candidate; break; fi
    done
  fi

  if [ -s "$PROFILE" ] && [ -n "$KEYBIN" ] && [ -x "$KEYBIN" ]; then
    if command -v pgrep >/dev/null 2>&1 && pgrep -x gptokeyb >/dev/null 2>&1; then
      echo "Fire4Nix: gptokeyb já está ativo; evitando instância duplicada." >&2
    else
      "$KEYBIN" -c "$PROFILE" &
      GAMEPAD_PID=$!
      sleep 0.15
      if ! kill -0 "$GAMEPAD_PID" 2>/dev/null; then
        wait "$GAMEPAD_PID" 2>/dev/null || true
        GAMEPAD_PID=""
        echo "Fire4Nix: gptokeyb encerrou durante a inicialização; navegador seguirá sem o auxiliar." >&2
      fi
    fi
  else
    echo "Fire4Nix: perfil ou gptokeyb indisponível; navegador seguirá sem controle auxiliar." >&2
  fi
fi

sh "$APP_DIR/scripts/fire4nix-launch.sh" "$@" &
BROWSER_PID=$!
wait "$BROWSER_PID"
RESULT=$?
BROWSER_PID=""
exit "$RESULT"
