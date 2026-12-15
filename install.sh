#!/bin/sh
# Portable, non-root installer. It copies Fire4Nix into a user-selected folder.
set -eu
SOURCE_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
DEST_DIR="${1:-${FIRE4NIX_INSTALL_DIR:-$HOME/Applications/Fire4Nix}}"
if [ "$DEST_DIR" = "$SOURCE_DIR" ]; then
  echo "Destino não pode ser o próprio diretório de origem." >&2
  exit 2
fi
mkdir -p "$DEST_DIR"
# Preserve user data and configuration already present at the destination.
for item in Fire4Nix.sh scripts input ui docs tests; do
  [ -e "$SOURCE_DIR/$item" ] || continue
  if [ -d "$SOURCE_DIR/$item" ]; then
    mkdir -p "$DEST_DIR/$item"
    cp -R "$SOURCE_DIR/$item/." "$DEST_DIR/$item/"
  else
    cp "$SOURCE_DIR/$item" "$DEST_DIR/$item"
  fi
done
chmod +x "$DEST_DIR/Fire4Nix.sh" "$DEST_DIR/scripts/"*.sh 2>/dev/null || true
printf 'Fire4Nix copiado para: %s\n' "$DEST_DIR"
printf 'Inicie com: sh "%s/Fire4Nix.sh"\n' "$DEST_DIR"
