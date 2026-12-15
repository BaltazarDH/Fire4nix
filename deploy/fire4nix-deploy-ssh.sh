#!/bin/sh
# Deploy the current clean Git commit to a ROCKNIX device over SSH.
# Usage: sh deploy/fire4nix-deploy-ssh.sh user@rocknix-ip
set -eu

TARGET=${1:-}
if [ -z "$TARGET" ]; then
  echo "Uso: sh deploy/fire4nix-deploy-ssh.sh usuario@IP_DO_ROCKNIX" >&2
  exit 2
fi

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

for cmd in git tar ssh scp; do
  command -v "$cmd" >/dev/null 2>&1 || {
    echo "Dependência ausente no computador: $cmd" >&2
    exit 127
  }
done

if [ -n "$(git status --porcelain)" ]; then
  echo "Árvore Git não está limpa. Faça commit ou descarte as alterações antes de implantar." >&2
  exit 2
fi

for file in Fire4Nix.sh scripts/fire4nix-launch.sh scripts/fire4nix-session.sh scripts/fire4nix-check.sh input/fire4nix.gptk ui/home.html; do
  [ -f "$file" ] || {
    echo "Arquivo obrigatório ausente: $file" >&2
    exit 2
  }
done

COMMIT=$(git rev-parse HEAD)
BRANCH=$(git rev-parse --abbrev-ref HEAD)
STAMP=$(date '+%Y%m%d%H%M%S')
ARCHIVE=$(mktemp "${TMPDIR:-/tmp}/fire4nix.XXXXXX.tar.gz")
REMOTE_ARCHIVE="/tmp/fire4nix-deploy-$$.tar.gz"

cleanup() {
  rm -f "$ARCHIVE"
}
trap cleanup 0 HUP INT TERM

echo "Projeto: Fire4Nix"
echo "Branch: $BRANCH"
echo "Commit: $COMMIT"
echo "Destino remoto: $TARGET:~/Fire4Nix"
echo "Criando pacote..."
git archive --format=tar.gz --output="$ARCHIVE" HEAD

echo "Enviando pacote por SSH..."
scp "$ARCHIVE" "$TARGET:$REMOTE_ARCHIVE"

echo "Validando e instalando no ROCKNIX..."
ssh "$TARGET" "sh -s -- '$REMOTE_ARCHIVE' '$COMMIT' '$STAMP'" <<'REMOTE_SCRIPT'
set -eu
ARCHIVE=$1
COMMIT=$2
STAMP=$3
HOME_DIR=${HOME:?HOME não definido na sessão SSH}
DEST="$HOME_DIR/Fire4Nix"
STAGE="$HOME_DIR/.Fire4Nix.stage.$$"
BACKUP="$HOME_DIR/Fire4Nix.backup.$STAMP"
SWAPPED=0

rollback() {
  code=$?
  trap - 0 HUP INT TERM
  if [ -d "$BACKUP" ]; then
    [ ! -e "$DEST" ] || rm -rf "$DEST"
    mv "$BACKUP" "$DEST" || true
  elif [ "$SWAPPED" -eq 1 ]; then
    rm -rf "$DEST"
  fi
  rm -rf "$STAGE"
  rm -f "$ARCHIVE"
  exit "$code"
}
trap rollback 0 HUP INT TERM

[ -f "$ARCHIVE" ] || { echo "Pacote não encontrado: $ARCHIVE" >&2; exit 1; }
mkdir -p "$STAGE"
tar -xzf "$ARCHIVE" -C "$STAGE"

for file in Fire4Nix.sh scripts/fire4nix-launch.sh scripts/fire4nix-session.sh scripts/fire4nix-check.sh input/fire4nix.gptk ui/home.html; do
  [ -f "$STAGE/$file" ] || { echo "Pacote incompleto: $file" >&2; exit 1; }
done

for file in "$STAGE/Fire4Nix.sh" "$STAGE/install.sh" "$STAGE/scripts/"*.sh; do
  [ -f "$file" ] || continue
  sh -n "$file" || { echo "Erro de sintaxe shell: $file" >&2; exit 1; }
done

chmod 755 "$STAGE/Fire4Nix.sh" "$STAGE/scripts/"*.sh
printf '%s\n' "$COMMIT" > "$STAGE/.fire4nix-deployed-commit"

if [ -e "$DEST" ]; then
  mv "$DEST" "$BACKUP"
  echo "Backup preservado em: $BACKUP"
fi

mv "$STAGE" "$DEST"
SWAPPED=1

# Verify the installed copy before declaring success.
[ -s "$DEST/Fire4Nix.sh" ]
[ -s "$DEST/scripts/fire4nix-launch.sh" ]
[ -s "$DEST/ui/home.html" ]
sh -n "$DEST/Fire4Nix.sh"
sh -n "$DEST/scripts/fire4nix-launch.sh"
sh -n "$DEST/scripts/fire4nix-session.sh"
sh -n "$DEST/scripts/fire4nix-check.sh"

rm -f "$ARCHIVE"
trap - 0 HUP INT TERM
echo "DEPLOY_OK=1"
echo "INSTALL_DIR=$DEST"
echo "DEPLOYED_COMMIT=$COMMIT"
echo "Próximo passo: cd '$DEST' && sh scripts/fire4nix-check.sh"
REMOTE_SCRIPT

echo "Implantação concluída. Nenhum pacote do sistema foi instalado e o navegador não foi iniciado."
