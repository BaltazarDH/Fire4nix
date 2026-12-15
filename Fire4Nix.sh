#!/bin/sh
# Fire4Nix entry point for ROCKNIX / R36S / R36H.
# Run this file directly from the extracted Fire4Nix directory.
set -eu
APP_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
if [ ! -f "$APP_DIR/scripts/fire4nix-launch.sh" ]; then
  echo "Fire4Nix: launcher não encontrado em $APP_DIR/scripts" >&2
  exit 1
fi
exec sh "$APP_DIR/scripts/fire4nix-launch.sh" "$@"
