#!/bin/sh
set -eu

ARCHIVE=${1:-}
STORAGE_ROOT=${FIRE4NIX_STORAGE_ROOT:-/storage}
DEST="$STORAGE_ROOT/Fire4Nix"
STAGE="$STORAGE_ROOT/.Fire4Nix-stage.$$"
BACKUP="$STORAGE_ROOT/.Fire4Nix-backup.$$"
OLD_MOVED=0
NEW_INSTALLED=0

if [ -z "$ARCHIVE" ] || [ ! -f "$ARCHIVE" ]; then
  echo "Uso: sh fire4nix-install-runtime.sh /storage/Download/fire4nix-runtime.tar.gz" >&2
  exit 2
fi

if [ "$(uname -m)" != aarch64 ]; then
  echo "Este runtime só pode ser instalado no ROCKNIX AArch64 do R36H." >&2
  exit 1
fi

for command_name in tar gzip awk; do
  command -v "$command_name" >/dev/null 2>&1 || {
    echo "Comando necessário ausente no ROCKNIX: $command_name" >&2
    exit 127
  }
done

[ -d "$STORAGE_ROOT" ] && [ -w "$STORAGE_ROOT" ] || {
  echo "$STORAGE_ROOT não está gravável; não foi feita nenhuma alteração." >&2
  exit 1
}
[ ! -L "$DEST" ] || {
  echo "Recusando substituir um link simbólico: $DEST" >&2
  exit 1
}
[ ! -e "$STAGE" ] && [ ! -e "$BACKUP" ] || {
  echo "Caminho temporário de instalação já existe." >&2
  exit 1
}

gzip -t "$ARCHIVE" || {
  echo "Arquivo gzip inválido." >&2
  exit 1
}
ARCHIVE_CONTENTS=$(tar -tzf "$ARCHIVE") || {
  echo "Não foi possível ler o conteúdo do bundle." >&2
  exit 1
}
printf '%s\n' "$ARCHIVE_CONTENTS" | awk '
  {
    if (index($0, "/") == 1) bad=1
    n=split($0,a,"/")
    if (a[1] != "Fire4Nix") bad=1
    for (i=1;i<=n;i++) if (a[i]==".." || a[i]==".") bad=1
  }
  END { if (bad) exit 1 }
' || {
  echo "Arquivo inválido ou contém caminhos fora do bundle Fire4Nix." >&2
  exit 1
}

# Do not extract archive links or special files. The bundle producer
# dereferences its vetted internal shared-library symlinks before packing.
tar -tvzf "$ARCHIVE" | awk '
  substr($0,1,1) != "-" && substr($0,1,1) != "d" { bad=1 }
  END { if (bad) exit 1 }
' || {
  echo "Arquivo contém links ou tipos especiais; extração recusada." >&2
  exit 1
}

cleanup() {
  code=$?
  trap - 0 HUP INT TERM
  if [ "$code" -ne 0 ]; then
    if [ "$NEW_INSTALLED" -eq 1 ]; then
      rm -rf "$DEST"
    fi
    if [ "$OLD_MOVED" -eq 1 ] && [ -d "$BACKUP" ]; then
      mv "$BACKUP" "$DEST" || echo "Falha ao restaurar backup: $BACKUP" >&2
    fi
  fi
  rm -rf "$STAGE"
  exit "$code"
}
trap cleanup 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir "$STAGE"
tar -xzf "$ARCHIVE" -C "$STAGE"
BUNDLE="$STAGE/Fire4Nix"

for file in \
  "$BUNDLE/bin/fire4nix-launcher" \
  "$BUNDLE/bin/fire4nix-browser" \
  "$BUNDLE/bin/bwrap" \
  "$BUNDLE/bin/xdg-dbus-proxy" \
  "$BUNDLE/libexec/WPEWebProcess" \
  "$BUNDLE/libexec/WPENetworkProcess" \
  "$BUNDLE/libexec/WPEGPUProcess"; do
  [ -x "$file" ] || {
    echo "Runtime incompleto; executável/arquivo ausente: $file" >&2
    exit 1
  }
done

[ -f "$BUNDLE/lib/gio/modules/libgiognutls.so" ] || {
  echo "Runtime incompleto; módulo TLS GIO ausente." >&2
  exit 1
}

for library in libWPEWebKit-2.0.so libWPEPlatform-2.0.so; do
  found=0
  for match in "$BUNDLE/lib/$library"*; do
    if [ -f "$match" ]; then found=1; break; fi
  done
  [ "$found" -eq 1 ] || {
    echo "Runtime incompleto; biblioteca WPE ausente: $library" >&2
    exit 1
  }
done

sh -n "$BUNDLE/bin/fire4nix-browser"

# Keep user configuration and saved data across runtime upgrades.
for persistent in config data cache; do
  if [ -d "$DEST/$persistent" ]; then
    cp -a "$DEST/$persistent" "$BUNDLE/$persistent"
  fi
done

if [ -e "$DEST" ]; then
  mv "$DEST" "$BACKUP"
  OLD_MOVED=1
fi
NEW_INSTALLED=1
mv "$BUNDLE" "$DEST"

[ -x "$DEST/bin/fire4nix-launcher" ]
[ -x "$DEST/bin/fire4nix-browser" ]
[ -s "$DEST/ui/home.html" ]
[ -x "$DEST/libexec/WPEWebProcess" ]
[ -d "$DEST/lib/gio/modules" ]

NEW_INSTALLED=0
OLD_MOVED=0
trap - 0 HUP INT TERM
[ ! -e "$BACKUP" ] || rm -rf "$BACKUP"
rm -rf "$STAGE"

echo "RUNTIME_INSTALL_OK=1"
echo "INSTALL_DIR=$DEST"
echo "Inicie a partir da sessão gráfica Sway/Wayland do ROCKNIX:"
echo "  sh $DEST/bin/fire4nix-browser https://example.org"
