#!/bin/sh
# Runtime wrapper for the relocatable Fire4Nix WPE bundle.
# The bundle is staged under /storage/Fire4Nix; no writes are made to /usr.

set -eu

ROOT=${FIRE4NIX_ROOT:-/storage/Fire4Nix}

if [ ! -x "$ROOT/bin/fire4nix-launcher" ]; then
  echo "Fire4Nix launcher not found: $ROOT/bin/fire4nix-launcher" >&2
  exit 127
fi

export WPE_PLATFORM=wayland
export WEBKIT_EXEC_PATH="$ROOT/libexec"
export GIO_EXTRA_MODULES="$ROOT/lib/gio/modules${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}"
export LD_LIBRARY_PATH="$ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

export XDG_CONFIG_HOME="$ROOT/config"
export XDG_CACHE_HOME="$ROOT/cache"
export XDG_DATA_HOME="$ROOT/data"

mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"

exec "$ROOT/bin/fire4nix-launcher" "$@"
