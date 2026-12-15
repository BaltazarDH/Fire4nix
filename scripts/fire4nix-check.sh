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
if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -S "$XDG_RUNTIME_DIR/${WAYLAND_DISPLAY:-wayland-0}" ]; then
  echo 'wayland_socket=present'
else
  echo 'wayland_socket=not-confirmed'
fi
for tool in curl wget gptokeyb cog wpe-launcher wpewebkit-mini-browser chromium chromium-browser firefox; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf 'tool_%s=%s\n' "$tool" "$(command -v "$tool")"
  else
    printf 'tool_%s=missing\n' "$tool"
  fi
done
if [ -n "$FLATPAK_BIN" ] && [ -x "$FLATPAK_BIN" ]; then
  printf 'flatpak_bin=%s\n' "$FLATPAK_BIN"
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
