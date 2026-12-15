#!/bin/sh
# Non-destructive Fire4Nix / ROCKNIX diagnostic.
set -u
APP_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FLATPAK_BIN="${FIRE4NIX_FLATPAK_BIN:-}"
if [ -z "$FLATPAK_BIN" ] && command -v flatpak >/dev/null 2>&1; then FLATPAK_BIN=$(command -v flatpak); fi
if [ -z "$FLATPAK_BIN" ] && [ -x /storage/.kodi/addons/tools.flatpak/bin/flatpak ]; then FLATPAK_BIN=/storage/.kodi/addons/tools.flatpak/bin/flatpak; fi
printf 'Fire4Nix diagnostic\n'
printf 'date=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null || echo unknown)"
printf 'kernel=%s\n' "$(uname -sr 2>/dev/null || echo unknown)"
printf 'arch=%s\n' "$(uname -m 2>/dev/null || echo unknown)"
printf 'libc=%s\n' "$(getconf GNU_LIBC_VERSION 2>/dev/null || echo unknown)"
printf 'app_dir=%s\n' "$APP_DIR"
printf 'uid=%s\n' "$(id -u 2>/dev/null || echo unknown)"
printf 'wayland_display=%s\n' "${WAYLAND_DISPLAY:-unset}"
printf 'xdg_runtime_dir=%s\n' "${XDG_RUNTIME_DIR:-unset}"
WAYLAND_SOCKET=""
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
  case "$WAYLAND_DISPLAY" in
    /*) WAYLAND_SOCKET=$WAYLAND_DISPLAY ;;
    *) [ -n "${XDG_RUNTIME_DIR:-}" ] && WAYLAND_SOCKET="$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ;;
  esac
elif [ -n "${XDG_RUNTIME_DIR:-}" ]; then
  WAYLAND_SOCKET="$XDG_RUNTIME_DIR/wayland-0"
fi
if [ -n "$WAYLAND_SOCKET" ] && [ -S "$WAYLAND_SOCKET" ]; then
  printf 'wayland_socket=present:%s\n' "$WAYLAND_SOCKET"
else
  printf 'wayland_socket=not-confirmed:%s\n' "${WAYLAND_SOCKET:-unset}"
fi
if [ -n "${DISPLAY:-}" ]; then printf 'x11_display=%s\n' "$DISPLAY"; else echo 'x11_display=unset'; fi
for tool in curl wget gptokeyb cog wpe-launcher wpewebkit-mini-browser chromium chromium-browser firefox pgrep; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf 'tool_%s=%s\n' "$tool" "$(command -v "$tool")"
  else
    printf 'tool_%s=missing\n' "$tool"
  fi
done
PROFILE="${FIRE4NIX_GAMEPAD_PROFILE:-$APP_DIR/input/fire4nix.gptk}"
if [ -s "$PROFILE" ]; then
  printf 'gamepad_profile=present:%s\n' "$PROFILE"
else
  printf 'gamepad_profile=missing:%s\n' "$PROFILE"
fi
if command -v gptokeyb >/dev/null 2>&1; then
  echo 'gamepad_helper=available'
else
  echo 'gamepad_helper=missing'
fi
if command -v pgrep >/dev/null 2>&1 && pgrep -x gptokeyb >/dev/null 2>&1; then
  echo 'gamepad_process=running'
else
  echo 'gamepad_process=not-detected'
fi
if [ -n "$FLATPAK_BIN" ] && [ -x "$FLATPAK_BIN" ]; then
  printf 'flatpak_bin=%s\n' "$FLATPAK_BIN"
  "$FLATPAK_BIN" --version 2>/dev/null | sed 's/^/flatpak_version=/'
  for app in org.chromium.Chromium com.brave.Browser org.mozilla.firefox; do
    if "$FLATPAK_BIN" info "$app" >/dev/null 2>&1; then
      printf 'flatpak_%s=installed\n' "$app"
    else
      printf 'flatpak_%s=missing\n' "$app"
    fi
  done
else
  echo 'flatpak_bin=missing'
fi
if command -v curl >/dev/null 2>&1; then
  if curl -fsSI --connect-timeout 3 --max-time 6 https://example.com >/dev/null 2>&1; then
    echo 'https_probe=ok'
  else
    echo 'https_probe=failed_or_blocked'
  fi
else
  echo 'https_probe=not_run'
fi
echo 'diagnostic_complete=yes'
