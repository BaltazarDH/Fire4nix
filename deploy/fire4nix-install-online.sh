#!/bin/sh
# Download and install Fire4Nix directly on ROCKNIX from a private GitHub repo.
# Usage: sh fire4nix-install-online.sh [branch-or-tag]
set -eu
umask 077

OWNER_REPO="BaltazarDH/Fire4nix"
DEFAULT_REF="feature/rocknix-direct-network-install"
REF=${1:-${FIRE4NIX_REF:-$DEFAULT_REF}}
HOME_DIR=${HOME:?HOME não definido}
DEST="$HOME_DIR/Fire4Nix"
STAMP=$(date '+%Y%m%d%H%M%S')
WORK=$(mktemp -d "$HOME_DIR/.fire4nix-download.XXXXXX")
ARCHIVE="$WORK/source.tar.gz"
UNPACK="$WORK/unpacked"
CURL_CONFIG="$WORK/curl.conf"
BACKUP="$HOME_DIR/Fire4Nix.backup.$STAMP"
SWAPPED=0
TOKEN=${FIRE4NIX_GITHUB_TOKEN:-}

cleanup() {
  code=$?
  trap - 0 HUP INT TERM
  if [ "$code" -ne 0 ]; then
    if [ -d "$BACKUP" ]; then
      [ ! -e "$DEST" ] || rm -rf "$DEST"
      mv "$BACKUP" "$DEST" || true
    elif [ "$SWAPPED" -eq 1 ]; then
      rm -rf "$DEST"
    fi
  fi
  unset TOKEN
  rm -rf "$WORK"
  exit "$code"
}
trap cleanup 0 HUP INT TERM

command -v curl >/dev/null 2>&1 || { echo "curl não encontrado no ROCKNIX." >&2; exit 127; }
command -v tar >/dev/null 2>&1 || { echo "tar não encontrado no ROCKNIX." >&2; exit 127; }
command -v mktemp >/dev/null 2>&1 || { echo "mktemp não encontrado." >&2; exit 127; }

if [ -z "$TOKEN" ]; then
  [ -t 0 ] || { echo "Execute em terminal interativo para informar o token com segurança." >&2; exit 2; }
  printf "Token GitHub (somente leitura de Contents): "
  stty -echo
  IFS= read -r TOKEN
  stty echo
  printf "\n"
fi
[ -n "$TOKEN" ] || { echo "Token vazio." >&2; exit 2; }

# Keep credentials in a private temporary curl config. curl strips auth
# credentials on cross-host redirects unless --location-trusted is enabled.
printf 'user = "x-access-token:%s"\n' "$TOKEN" > "$CURL_CONFIG"
unset TOKEN
chmod 600 "$CURL_CONFIG"

REF_ENCODED=$(printf '%s' "$REF" | sed 's|/|%2F|g')
URL="https://api.github.com/repos/$OWNER_REPO/tarball/$REF_ENCODED"

echo "Projeto: $OWNER_REPO"
echo "Referência: $REF"
echo "Baixando do GitHub..."
curl --config "$CURL_CONFIG" -fL --retry 2 --connect-timeout 15 --max-time 240 \
  -H 'Accept: application/vnd.github+json' \
  -H 'X-GitHub-Api-Version: 2022-11-28' \
  "$URL" -o "$ARCHIVE"

mkdir -p "$UNPACK"
tar -xzf "$ARCHIVE" -C "$UNPACK"
set -- "$UNPACK"/*
[ "$#" -eq 1 ] && [ -d "$1" ] || { echo "Arquivo baixado não tem estrutura esperada." >&2; exit 1; }
SOURCE_DIR=$1

for file in Fire4Nix.sh scripts/fire4nix-launch.sh scripts/fire4nix-session.sh scripts/fire4nix-check.sh input/fire4nix.gptk ui/home.html; do
  [ -f "$SOURCE_DIR/$file" ] || { echo "Pacote incompleto: $file" >&2; exit 1; }
done

for file in "$SOURCE_DIR/Fire4Nix.sh" "$SOURCE_DIR/install.sh" "$SOURCE_DIR/scripts/"*.sh; do
  [ -f "$file" ] || continue
  sh -n "$file" || { echo "Falha na sintaxe: $file" >&2; exit 1; }
done

chmod 755 "$SOURCE_DIR/Fire4Nix.sh" "$SOURCE_DIR/scripts/"*.sh
printf '%s\n' "$REF" > "$SOURCE_DIR/.fire4nix-deployed-ref"

if [ -e "$DEST" ]; then
  mv "$DEST" "$BACKUP"
  echo "Backup anterior: $BACKUP"
fi
mv "$SOURCE_DIR" "$DEST"
SWAPPED=1

[ -s "$DEST/Fire4Nix.sh" ]
[ -s "$DEST/scripts/fire4nix-launch.sh" ]
[ -s "$DEST/ui/home.html" ]
sh -n "$DEST/Fire4Nix.sh"
sh -n "$DEST/scripts/fire4nix-launch.sh"
sh -n "$DEST/scripts/fire4nix-session.sh"
sh -n "$DEST/scripts/fire4nix-check.sh"

echo "DOWNLOAD_INSTALL_OK=1"
echo "INSTALL_DIR=$DEST"
echo "DEPLOYED_REF=$REF"
echo "Próximo passo: cd '$DEST' && sh scripts/fire4nix-check.sh"
echo "O navegador não foi iniciado e nenhum pacote do sistema foi instalado."
trap - 0 HUP INT TERM
rm -rf "$WORK"
