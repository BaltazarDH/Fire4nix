#!/bin/sh
# Copy experimental Fire4Nix package recipes and project-local overrides
# into a ROCKNIX source checkout. Host-side only; never run on the R36H.
#
# Usage: sh apply-overlay.sh /path/to/ROCKNIX

set -eu

ROCKNIX_ROOT=${1:-}
if [ -z "$ROCKNIX_ROOT" ] || [ ! -f "$ROCKNIX_ROOT/scripts/build" ]; then
  echo "Usage: $0 /path/to/ROCKNIX-checkout" >&2
  exit 2
fi

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PACKAGES_DIR="$SCRIPT_DIR/packages"
OVERRIDES_DIR="$SCRIPT_DIR/overrides/projects/ROCKNIX/packages"

preflight_new() {
  source_file=$1
  destination_file=$2

  if [ ! -f "$source_file" ]; then
    echo "Missing overlay source: $source_file" >&2
    exit 1
  fi

  if [ -e "$destination_file" ]; then
    echo "Refusing to overwrite existing file: $destination_file" >&2
    echo "Review the existing ROCKNIX package and merge changes manually." >&2
    exit 1
  fi
}

copy_new() {
  source_file=$1
  destination_file=$2

  if [ ! -f "$source_file" ]; then
    echo "Missing overlay source: $source_file" >&2
    exit 1
  fi

  if [ -e "$destination_file" ]; then
    echo "Refusing to overwrite existing file: $destination_file" >&2
    echo "Review the existing ROCKNIX package and merge changes manually." >&2
    exit 1
  fi

  mkdir -p "$(dirname -- "$destination_file")"
  cp -p "$source_file" "$destination_file"
  echo "COPIED $destination_file"
}

# Validate every source and destination before writing anything.
preflight_new "$PACKAGES_DIR/libtasn1/package.mk" "$ROCKNIX_ROOT/packages/security/libtasn1/package.mk"
preflight_new "$PACKAGES_DIR/libpsl/package.mk" "$ROCKNIX_ROOT/packages/network/libpsl/package.mk"
preflight_new "$PACKAGES_DIR/glib-networking/package.mk" "$ROCKNIX_ROOT/packages/network/glib-networking/package.mk"
preflight_new "$PACKAGES_DIR/libsoup/package.mk" "$ROCKNIX_ROOT/packages/web/libsoup/package.mk"
preflight_new "$PACKAGES_DIR/wpewebkit/package.mk" "$ROCKNIX_ROOT/packages/web/wpewebkit/package.mk"
preflight_new "$PACKAGES_DIR/fire4nix-launcher/package.mk" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/package.mk"
preflight_new "$SCRIPT_DIR/launcher/fire4nix-launcher.c" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/launcher/fire4nix-launcher.c"
preflight_new "$SCRIPT_DIR/launcher/Makefile" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/launcher/Makefile"
preflight_new "$SCRIPT_DIR/launcher/fire4nix-browser.sh" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/launcher/fire4nix-browser.sh"
preflight_new "$OVERRIDES_DIR/devel/icu/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/devel/icu/package.mk"
preflight_new "$OVERRIDES_DIR/graphics/harfbuzz-icu/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk"
preflight_new "$OVERRIDES_DIR/security/libseccomp/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/security/libseccomp/package.mk"
preflight_new "$OVERRIDES_DIR/wayland/wayland-protocols/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk"

copy_new "$PACKAGES_DIR/libtasn1/package.mk" "$ROCKNIX_ROOT/packages/security/libtasn1/package.mk"
copy_new "$PACKAGES_DIR/libpsl/package.mk" "$ROCKNIX_ROOT/packages/network/libpsl/package.mk"
copy_new "$PACKAGES_DIR/glib-networking/package.mk" "$ROCKNIX_ROOT/packages/network/glib-networking/package.mk"
copy_new "$PACKAGES_DIR/libsoup/package.mk" "$ROCKNIX_ROOT/packages/web/libsoup/package.mk"
copy_new "$PACKAGES_DIR/wpewebkit/package.mk" "$ROCKNIX_ROOT/packages/web/wpewebkit/package.mk"
copy_new "$PACKAGES_DIR/fire4nix-launcher/package.mk" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/package.mk"
copy_new "$SCRIPT_DIR/launcher/fire4nix-launcher.c" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/launcher/fire4nix-launcher.c"
copy_new "$SCRIPT_DIR/launcher/Makefile" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/launcher/Makefile"
copy_new "$SCRIPT_DIR/launcher/fire4nix-browser.sh" "$ROCKNIX_ROOT/packages/web/fire4nix-launcher/launcher/fire4nix-browser.sh"

copy_new "$OVERRIDES_DIR/devel/icu/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/devel/icu/package.mk"
copy_new "$OVERRIDES_DIR/graphics/harfbuzz-icu/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk"
copy_new "$OVERRIDES_DIR/security/libseccomp/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/security/libseccomp/package.mk"
copy_new "$OVERRIDES_DIR/wayland/wayland-protocols/package.mk" "$ROCKNIX_ROOT/projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk"

echo
echo "OVERLAY_APPLIED=1"
echo "No package was built or installed."
echo "Next: inspect the copied files, then run the package-by-package build commands from packaging/rocknix/README.md."
