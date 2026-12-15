#!/bin/sh
# One-shot online installer for ROCKNIX. Run while the GitHub repo is public.
# Usage: sh fire4nix-install-online.sh [branch-or-commit]
set -eu

OWNER="BaltazarDH"
REPO="Fire4nix"
DEFAULT_REF="f549b22d5e0d2afbd6b3003e80e9b6d3dfc2d90c775183b8345e0460a3b82ffe"
REF=${1:-$DEFAULT_REF}

case "$REF" in
  ""|*[!A-Za-z0-9._/-]*|*..*)
    echo "Referencia Git inválida." >&2
    exit 2
    ;;
esac

HOME_DIR=${HOME:?HOME não definido}
DEST="$HOME_DIR/Fire4Nix"
STAMP=$(date '+%Y%m%d%H%M%S')
WORK="${TMPDIR:-/tmp}/fire4nix-online-$$"
ARCHIVE="$WORK/source.tar.gz"
STAGE="$WORK/stage"
BACKUP="$HOME_DIR/Fire4Nix.backup.$STAMP"
SWAPPED=0

cleanup() {
  code=$?
  trap - 0 HUP INT TERM
  if [ "$code" -ne 0 ]; then
    if [ -d "$BACKUP" ]; then
      echo "Falha na instalação; restaurando o backup..." >&2
      [ ! -e "$DEST" ] || rm -rf "$DEST"
      mv "$BACKUP" "$DEST" || true
    elif [ "$SWAPPED" -eq 1 ]; then
      echo "Falha na verificação; removendo a instalação incompleta..." >&2
      rm -rf "$DEST"
    fi
  fi
  rm -rf "$WORK"
  exit "$code"
}
trap cleanup 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p "$WORK" "$STAGE"

URL="https://codeload.github.com/$OWNER/$REPO/tar.gz/$REF"
echo "Fire4Nix: baixando referência $REF"
echo "Origem: $URL"

if command -v curl >/dev/null 2>&1; then
  curl --fail --location --silent --show-error --proto '=https' --tlsv1.2 "$URL" -o "$ARCHIVE"
elif command -v wget >/dev/null 2>&1; then
  # wget mantém a validação TLS padrão; não usar --no-check-certificate.
  wget -O "$ARCHIVE" "$URL"
else
  echo "É necessário curl ou wget com suporte HTTPS." >&2
  exit 127
fi

[ -s "$ARCHIVE" ] || { echo "Download vazio." >&2; exit 1; }
gzip -t "$ARCHIVE" || { echo "Arquivo gzip inválido." >&2; exit 1; }

# Reject absolute paths and parent traversal before extraction.
tar -tzf "$ARCHIVE" | awk '
  {
    if (index($0, "/") == 1) bad=1
    n=split($0,a,"/")
    for (i=1;i<=n;i++) if (a[i]=="..") bad=1
  }
  END { if (bad) exit 1 }
' || { echo "Arquivo contém caminho inseguro." >&2; exit 1; }

tar -xzf "$ARCHIVE" -C "$STAGE" --strip-components=1

for file in Fire4Nix.sh install.sh scripts/fire4nix-launch.sh scripts/fire4nix-session.sh scripts/fire4nix-check.sh input/fire4nix.gptk ui/home.html; do
  [ -s "$STAGE/$file" ] || { echo "Pacote incompleto: $file" >&2; exit 1; }
done

for file in "$STAGE/Fire4Nix.sh" "$STAGE/install.sh" "$STAGE/scripts/"*.sh; do
  [ -f "$file" ] || continue
  sh -n "$file" || { echo "Erro de sintaxe shell: $file" >&2; exit 1; }
done

chmod 755 "$STAGE/Fire4Nix.sh" "$STAGE/install.sh" "$STAGE/scripts/"*.sh
printf '%s\n' "$REF" > "$STAGE/.fire4nix-deployed-ref"

if [ -e "$DEST" ]; then
  mv "$DEST" "$BACKUP"
  echo "Backup preservado em: $BACKUP"
fi

mv "$STAGE" "$DEST"
SWAPPED=1

# Verify critical files after installation.
[ -s "$DEST/Fire4Nix.sh" ]
[ -s "$DEST/scripts/fire4nix-launch.sh" ]
[ -s "$DEST/scripts/fire4nix-check.sh" ]
sh -n "$DEST/Fire4Nix.sh"
sh -n "$DEST/scripts/fire4nix-launch.sh"
sh -n "$DEST/scripts/fire4nix-session.sh"
sh -n "$DEST/scripts/fire4nix-check.sh"

trap - 0 HUP INT TERM
rm -rf "$WORK"
echo "ONLINE_INSTALL_OK=1"
echo "INSTALL_DIR=$DEST"
echo "SOURCE_REF=$REF"
echo "Próximo passo: cd '$DEST' && sh scripts/fire4nix-check.sh"
echo "O navegador não foi iniciado. Nenhum pacote do ROCKNIX foi instalado."
