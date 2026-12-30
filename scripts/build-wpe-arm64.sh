#!/bin/sh
set -eu
APP=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${FIRE4NIX_SYSROOT:?Set FIRE4NIX_SYSROOT to target SDK sysroot}"
: "${FIRE4NIX_CC:?Set FIRE4NIX_CC to target SDK C compiler}"
SYSROOT=$(CDPATH= cd -- "$FIRE4NIX_SYSROOT" && pwd)
[ "$SYSROOT" != / ] || exit 2
case "$("$FIRE4NIX_CC" -dumpmachine)" in aarch64*) ;; *) echo "Not ARM64" >&2; exit 2;; esac
export PKG_CONFIG_SYSROOT_DIR="$SYSROOT"
export PKG_CONFIG_LIBDIR="$SYSROOT/usr/lib/pkgconfig:$SYSROOT/usr/lib/aarch64-linux-gnu/pkgconfig:$SYSROOT/usr/share/pkgconfig:$SYSROOT/lib/pkgconfig"
unset PKG_CONFIG_PATH
pkg-config --atleast-version=2.54 wpe-webkit-2.0
pkg-config --exists wpe-platform-2.0 wpe-platform-wayland-2.0
BUILD="${FIRE4NIX_BUILD_DIR:-$APP/build/wpe-arm64}"
mkdir -p "$BUILD"
set --
case "${FIRE4NIX_NATIVE_KEYBOARD:-0}" in
  0) ;;
  1)
    : "${FIRE4NIX_LAYER_SHELL_XML:?Set path to wlr-layer-shell protocol XML}"
    : "${FIRE4NIX_XDG_SHELL_XML:?Set path to xdg-shell protocol XML}"
    set -- -DFIRE4NIX_NATIVE_KEYBOARD=ON \
      "-DFIRE4NIX_LAYER_SHELL_XML=$FIRE4NIX_LAYER_SHELL_XML" \
      "-DFIRE4NIX_XDG_SHELL_XML=$FIRE4NIX_XDG_SHELL_XML"
    ;;
  *) echo "FIRE4NIX_NATIVE_KEYBOARD must be 0 or 1" >&2; exit 2;;
esac
# Explicit OFF prevents reusing a build directory configured previously ON.
if [ "${FIRE4NIX_NATIVE_KEYBOARD:-0}" = 0 ]; then
  set -- -DFIRE4NIX_NATIVE_KEYBOARD=OFF
fi
cmake -S "$APP/native/wpe" -B "$BUILD" \
 -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
 -DCMAKE_C_COMPILER="$FIRE4NIX_CC" -DCMAKE_SYSROOT="$SYSROOT" \
 -DCMAKE_FIND_ROOT_PATH="$SYSROOT" \
 -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
 -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
 -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
 -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
 -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/storage/Fire4Nix/runtime "$@"
cmake --build "$BUILD" --parallel "${FIRE4NIX_JOBS:-2}"
readelf -h "$BUILD/fire4nix-wpe" | grep -q AArch64
readelf -d "$BUILD/fire4nix-wpe"
echo "ARM64 launcher built; runtime dependencies and physical execution remain unverified."
