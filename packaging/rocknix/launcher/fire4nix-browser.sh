#!/bin/sh
# Runtime wrapper for the relocatable Fire4Nix WPE bundle.
# The bundle is staged under /storage/Fire4Nix; no writes are made to /usr.

set -eu

ROOT=${FIRE4NIX_ROOT:-/storage/Fire4Nix}

if [ ! -x "$ROOT/bin/fire4nix-launcher" ]; then
  echo "Fire4Nix launcher not found: $ROOT/bin/fire4nix-launcher" >&2
  exit 127
fi

if [ -z "${XDG_RUNTIME_DIR:-}" ] || [ ! -d "$XDG_RUNTIME_DIR" ]; then
  echo "Fire4Nix must be launched from a ROCKNIX Wayland session (XDG_RUNTIME_DIR is unavailable)." >&2
  exit 1
fi

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
  echo "Fire4Nix must be launched from a ROCKNIX Wayland session (WAYLAND_DISPLAY is unavailable)." >&2
  exit 1
fi

case "$WAYLAND_DISPLAY" in
  /*) WAYLAND_SOCKET=$WAYLAND_DISPLAY ;;
  *) WAYLAND_SOCKET=$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY ;;
esac
if [ ! -S "$WAYLAND_SOCKET" ]; then
  echo "Fire4Nix cannot access the Wayland socket: $WAYLAND_SOCKET" >&2
  exit 1
fi

export WPE_PLATFORM=wayland
export GIO_EXTRA_MODULES="$ROOT/lib/gio/modules${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}"
export LD_LIBRARY_PATH="$ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

export XDG_CONFIG_HOME="$ROOT/config"
export XDG_CACHE_HOME="$ROOT/cache"
export XDG_DATA_HOME="$ROOT/data"

mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"

exec "$ROOT/bin/fire4nix-launcher" "$@"
