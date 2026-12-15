#!/bin/sh
# Lightweight browser launcher. It never installs or modifies system packages.
set -eu
APP_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
URL="${FIRE4NIX_START_URL:-file://$APP_DIR/ui/home.html}"
ENGINE="${FIRE4NIX_ENGINE:-auto}"
KIOSK="${FIRE4NIX_KIOSK:-1}"
case "$KIOSK" in
  0|1) ;;
  *) echo "FIRE4NIX_KIOSK inválido: use 0 ou 1." >&2; exit 2 ;;
esac
FLATPAK_BIN="${FIRE4NIX_FLATPAK_BIN:-}"
if [ -z "$FLATPAK_BIN" ] && command -v flatpak >/dev/null 2>&1; then FLATPAK_BIN=$(command -v flatpak); fi
if [ -z "$FLATPAK_BIN" ] && [ -x /storage/.kodi/addons/tools.flatpak/bin/flatpak ]; then FLATPAK_BIN=/storage/.kodi/addons/tools.flatpak/bin/flatpak; fi
usage() {
  echo "Uso: $0 [--list|--check] [URL]"
  echo "FIRE4NIX_ENGINE=auto|cog|wpe|wpe-mini|chromium|brave|firefox"
  echo "FIRE4NIX_KIOSK=1|0 (padrão: 1)"
}
have() { command -v "$1" >/dev/null 2>&1; }
flatpak_has() { [ -n "$FLATPAK_BIN" ] && [ -x "$FLATPAK_BIN" ] && "$FLATPAK_BIN" info "$1" >/dev/null 2>&1; }
list_engines() {
  found=0
  for bin in cog wpe-launcher wpewebkit-mini-browser chromium chromium-browser firefox; do
    if have "$bin"; then echo "native:$bin=$(command -v "$bin")"; found=1; fi
  done
  for app in org.chromium.Chromium com.brave.Browser org.mozilla.firefox; do
    if flatpak_has "$app"; then echo "flatpak:$app=installed"; found=1; fi
  done
  [ "$found" -eq 1 ] || echo "Nenhum motor detectado."
}
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then usage; exit 0; fi
if [ "${1:-}" = "--list" ]; then list_engines; exit 0; fi
if [ "${1:-}" = "--check" ]; then exec sh "$APP_DIR/scripts/fire4nix-check.sh"; fi
case "${1:-}" in
  [Hh][Tt][Tt][Pp]://*|[Hh][Tt][Tt][Pp][Ss]://*|[Ff][Ii][Ll][Ee]://*) URL="$1" ;;
  "") ;;
  *) usage >&2; exit 2 ;;
esac

# Validate the final URL too: FIRE4NIX_START_URL must not bypass the
# same scheme policy applied to command-line arguments.
case "$URL" in
  [Hh][Tt][Tt][Pp]://*|[Hh][Tt][Tt][Pp][Ss]://*|[Ff][Ii][Ll][Ee]://*) ;;
  *) echo "Esquema de URL não permitido: somente HTTP, HTTPS e file://." >&2; exit 2 ;;
esac
if [ "$ENGINE" = auto ]; then
  # Prefer maintained browser packages. WPE/Cog are legacy/experimental
  # candidates and must be selected explicitly until a WPEPlatform runtime
  # is confirmed on the target firmware.
  if flatpak_has org.chromium.Chromium; then ENGINE=chromium
  elif flatpak_has com.brave.Browser; then ENGINE=brave
  elif flatpak_has org.mozilla.firefox; then ENGINE=firefox
  elif have chromium; then ENGINE=chromium-native
  elif have chromium-browser; then ENGINE=chromium-browser
  elif have firefox; then ENGINE=firefox-native
  else
    echo "Nenhum motor compatível foi encontrado. Execute --list e --check; Cog/WPE pode ser selecionado explicitamente." >&2
    exit 127
  fi
fi
case "$ENGINE" in
  cog)
    have cog || { echo "Cog não instalado" >&2; exit 127; }
    exec cog "$URL"
    ;;
  wpe)
    have wpe-launcher || { echo "wpe-launcher não instalado" >&2; exit 127; }
    exec wpe-launcher "$URL"
    ;;
  wpe-mini)
    have wpewebkit-mini-browser || { echo "MiniBrowser WPE não instalado" >&2; exit 127; }
    exec wpewebkit-mini-browser "$URL"
    ;;
  chromium)
    flatpak_has org.chromium.Chromium || { echo "Chromium Flatpak não instalado" >&2; exit 127; }
    if [ "$KIOSK" = 1 ]; then
      exec "$FLATPAK_BIN" run "--filesystem=$APP_DIR:ro" org.chromium.Chromium --kiosk --no-first-run "$URL"
    fi
    exec "$FLATPAK_BIN" run "--filesystem=$APP_DIR:ro" org.chromium.Chromium "$URL"
    ;;
  brave)
    flatpak_has com.brave.Browser || { echo "Brave Flatpak não instalado" >&2; exit 127; }
    if [ "$KIOSK" = 1 ]; then
      exec "$FLATPAK_BIN" run "--filesystem=$APP_DIR:ro" com.brave.Browser --kiosk --no-first-run "$URL"
    fi
    exec "$FLATPAK_BIN" run "--filesystem=$APP_DIR:ro" com.brave.Browser "$URL"
    ;;
  firefox)
    flatpak_has org.mozilla.firefox || { echo "Firefox Flatpak não instalado" >&2; exit 127; }
    if [ "$KIOSK" = 1 ]; then
      exec "$FLATPAK_BIN" run "--filesystem=$APP_DIR:ro" org.mozilla.firefox --kiosk "$URL"
    fi
    exec "$FLATPAK_BIN" run "--filesystem=$APP_DIR:ro" org.mozilla.firefox "$URL"
    ;;
  chromium-native)
    if [ "$KIOSK" = 1 ]; then exec chromium --kiosk --no-first-run "$URL"; fi
    exec chromium "$URL"
    ;;
  chromium-browser)
    if [ "$KIOSK" = 1 ]; then exec chromium-browser --kiosk --no-first-run "$URL"; fi
    exec chromium-browser "$URL"
    ;;
  firefox-native)
    if [ "$KIOSK" = 1 ]; then exec firefox --kiosk "$URL"; fi
    exec firefox "$URL"
    ;;
  *) echo "Motor desconhecido: $ENGINE" >&2; usage >&2; exit 2 ;;
esac
