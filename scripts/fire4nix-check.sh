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
# Graphics inventory: read-only. This separates GPU driver, render nodes,
# compositor and user-space API probes without changing the system.
printf 'graphics_wayland=%s\n' "${WAYLAND_DISPLAY:-unset}"
printf 'graphics_xdg_session=%s\n' "${XDG_SESSION_TYPE:-unset}"
printf 'graphics_wlr_renderer=%s\n' "${WLR_RENDERER:-unset}"
printf 'graphics_gbm_backend=%s\n' "${GBM_BACKEND:-unset}"
printf 'graphics_egl_platform=%s\n' "${EGL_PLATFORM:-unset}"
printf 'graphics_mesa_driver_override=%s\n' "${MESA_LOADER_DRIVER_OVERRIDE:-unset}"
printf 'graphics_vk_icd_files=%s\n' "${VK_ICD_FILENAMES:-unset}"
if [ -r /proc/device-tree/compatible ]; then
  printf 'device_tree_compatible='
  tr '\000' ' ' < /proc/device-tree/compatible
  printf '\n'
else
  echo 'device_tree_compatible=unavailable'
fi
if [ -d /dev/dri ]; then
  echo 'drm_device_nodes=present'
  for node in /dev/dri/card* /dev/dri/renderD*; do
    [ -e "$node" ] || continue
    ls -l "$node" 2>/dev/null
  done
else
  echo 'drm_device_nodes=missing'
fi
for node in /sys/class/drm/card[0-9]; do
  [ -e "$node" ] || continue
  printf 'drm_card=%s\n' "${node##*/}"
  if [ -e "$node/device/driver" ]; then
    printf 'drm_driver=%s\n' "$(readlink -f "$node/device/driver" 2>/dev/null || echo unknown)"
  fi
  if [ -r "$node/device/uevent" ]; then
    sed -n '1,12p' "$node/device/uevent" | sed 's/^/drm_uevent=/'
  fi
done
if command -v lsmod >/dev/null 2>&1; then
  lsmod 2>/dev/null | grep -Ei 'panfrost|mali|rockchip|drm' | sed -n '1,25p' || true
else
  echo 'kernel_modules=lsmod_unavailable'
fi
if command -v ldconfig >/dev/null 2>&1; then
  ldconfig -p 2>/dev/null | grep -Ei 'lib(EGL|GLES|vulkan|mali|gbm|wayland)' | sed -n '1,35p' || true
else
  echo 'graphics_library_cache=ldconfig_unavailable'
fi
for tool in eglinfo es2_info glxinfo vulkaninfo wlr-randr swaymsg modetest; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf 'graphics_tool_%s=%s\n' "$tool" "$(command -v "$tool")"
  else
    printf 'graphics_tool_%s=missing\n' "$tool"
  fi
done
if command -v eglinfo >/dev/null 2>&1; then
  echo 'egl_probe_begin'
  if command -v timeout >/dev/null 2>&1; then
    timeout 8 eglinfo -B 2>&1 | sed -n '1,70p'
  else
    echo 'eglinfo_probe_skipped=no_timeout_command'
  fi
  echo 'egl_probe_end'
fi
if command -v vulkaninfo >/dev/null 2>&1; then
  echo 'vulkan_probe_begin'
  if command -v timeout >/dev/null 2>&1; then
    timeout 8 vulkaninfo --summary 2>&1 | sed -n '1,55p'
  else
    echo 'vulkaninfo_probe_skipped=no_timeout_command'
  fi
  echo 'vulkan_probe_end'
fi
if command -v swaymsg >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}" ]; then
  printf 'sway_version='
  swaymsg -t get_version 2>/dev/null | sed -n '1,3p'
fi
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
