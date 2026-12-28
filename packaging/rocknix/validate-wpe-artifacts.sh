#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <ROCKNIX build root> <Fire4Nix package target>" >&2
  exit 2
}

[[ $# -eq 2 ]] || usage

BUILD_ROOT=$1
PACKAGE=$2
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
FIRE4NIX_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
INSTALL_ROOT="$BUILD_ROOT/install_pkg"
RECIPE="$FIRE4NIX_ROOT/packaging/rocknix/packages/$PACKAGE/package.mk"

case "$PACKAGE" in
  libtasn1|libpsl|glib-networking|libsoup|wpewebkit|fire4nix-launcher) ;;
  *) echo "Unsupported Fire4Nix package target: $PACKAGE" >&2; exit 2 ;;
esac

[[ -d "$INSTALL_ROOT" ]] || {
  echo "Package staging directory not found: $INSTALL_ROOT" >&2
  exit 1
}
[[ -f "$RECIPE" ]] || {
  echo "Package recipe not found: $RECIPE" >&2
  exit 1
}

VERSION=$(awk -F'"' '$1 == "PKG_VERSION=" { print $2; exit }' "$RECIPE")
[[ -n "$VERSION" ]] || {
  echo "Could not read PKG_VERSION from $RECIPE" >&2
  exit 1
}

PACKAGE_STAGE="$INSTALL_ROOT/$PACKAGE-$VERSION"
[[ -d "$PACKAGE_STAGE" ]] || {
  echo "Selected package stage not found: $PACKAGE_STAGE" >&2
  exit 1
}

command -v file >/dev/null
command -v readelf >/dev/null

total_elf=0
package_elf=0
while IFS= read -r -d '' artifact; do
  description=$(file -b -- "$artifact")
  [[ "$description" == ELF* ]] || continue

  machine=$(LC_ALL=C readelf -h "$artifact" | awk -F: '/^[[:space:]]*Machine:/ { sub(/^[[:space:]]*/, "", $2); print $2; exit }')
  if [[ "$machine" != AArch64 ]]; then
    echo "Non-AArch64 ELF in package staging: $artifact ($machine)" >&2
    exit 1
  fi

  total_elf=$((total_elf + 1))
  case "$artifact" in
    "$PACKAGE_STAGE"/*) package_elf=$((package_elf + 1)) ;;
  esac
done < <(find "$INSTALL_ROOT" -type f -print0)

[[ "$package_elf" -gt 0 ]] || {
  echo "Selected package has no AArch64 ELF: $PACKAGE_STAGE" >&2
  exit 1
}
[[ "$total_elf" -gt 0 ]] || {
  echo "No AArch64 ELF files found in package staging." >&2
  exit 1
}

require_file() {
  local name=$1
  local match
  match=$(find "$INSTALL_ROOT" -type f -name "$name" -print -quit)
  if [[ -z "$match" ]]; then
    echo "Required WPE output missing: $name" >&2
    exit 1
  fi
}

if [[ "$PACKAGE" == wpewebkit || "$PACKAGE" == fire4nix-launcher ]]; then
  require_file 'libWPEWebKit-2.0.so*'
  require_file 'libWPEPlatform-2.0.so*'
  require_file WPEWebProcess
  require_file WPENetworkProcess
  require_file WPEGPUProcess
fi

if [[ "$PACKAGE" == fire4nix-launcher ]] &&
   [[ ! -f "$PACKAGE_STAGE/storage/Fire4Nix/bin/fire4nix-launcher" ]]; then
  echo "AArch64 launcher output missing from $PACKAGE_STAGE" >&2
  exit 1
fi

printf 'PACKAGE=%s\n' "$PACKAGE"
printf 'PACKAGE_VERSION=%s\n' "$VERSION"
printf 'ELF_AARCH64_COUNT=%s\n' "$total_elf"
printf 'PACKAGE_ELF_AARCH64_COUNT=%s\n' "$package_elf"
printf 'AARCH64_ARTIFACT_VALIDATION=PASS\n'
