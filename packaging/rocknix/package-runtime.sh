#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <ROCKNIX build root> <runtime archive path>" >&2
  exit 2
}

[[ $# -eq 2 ]] || usage

BUILD_ROOT=$1
OUTPUT_ARCHIVE=$2
INSTALL_ROOT="$BUILD_ROOT/install_pkg"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
FIRE4NIX_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
[[ -d "$INSTALL_ROOT" ]] || {
  echo "Package staging directory not found: $INSTALL_ROOT" >&2
  exit 1
}

OUTPUT_DIR=$(CDPATH= cd -- "$(dirname -- "$OUTPUT_ARCHIVE")" && pwd)
OUTPUT_NAME=$(basename -- "$OUTPUT_ARCHIVE")
TEMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/fire4nix-runtime.XXXXXX")
STAGE="$TEMP_ROOT/Fire4Nix"
TEMP_ARCHIVE="$OUTPUT_DIR/.$OUTPUT_NAME.tmp.$$"
mkdir -p "$STAGE/bin" "$STAGE/lib" "$STAGE/libexec"

cleanup() {
  rm -rf -- "$TEMP_ROOT"
  rm -f -- "$TEMP_ARCHIVE"
}
trap cleanup EXIT HUP INT TERM

package_stage() {
  local package=$1
  local -a matches=("$INSTALL_ROOT"/"$package"-*)
  if [[ ${#matches[@]} -ne 1 || ! -d ${matches[0]} ]]; then
    echo "Expected exactly one staged package for $package; found ${#matches[@]}." >&2
    exit 1
  fi
  printf '%s\n' "${matches[0]}"
}

copy_tree() {
  local source=$1
  local destination=$2
  [[ -d "$source" ]] || return 0
  mkdir -p "$destination"
  cp -a -- "$source/." "$destination/"
}

copy_shared_objects() {
  local source_root=$1
  [[ -d "$source_root" ]] || return 0

  while IFS= read -r -d '' source; do
    local name=${source##*/}
    case "$name" in
      libEGL.so*|libGLES*.so*|libgbm.so*|libdrm*.so*|libwayland-*.so*|libmali*|libvulkan.so*|libGL.so*)
        echo "Refusing to bundle ROCKNIX graphics library: $source" >&2
        exit 1
        ;;
    esac

    local destination="$STAGE/lib/$name"
    if [[ -e "$destination" || -L "$destination" ]]; then
      if [[ -L "$source" && -L "$destination" ]] &&
         [[ $(readlink -- "$source") == "$(readlink -- "$destination")" ]]; then
        continue
      fi
      if [[ ! -L "$source" && ! -L "$destination" ]] && cmp -s -- "$source" "$destination"; then
        continue
      fi
      echo "Conflicting runtime library basename: $name" >&2
      exit 1
    fi
    cp -a -- "$source" "$destination"
  done < <(find "$source_root" \( -type f -o -type l \) -name '*.so*' -print0)
}

copy_executable() {
  local package_dir=$1
  local executable=$2
  local -a matches=()
  mapfile -d '' matches < <(find "$package_dir" -type f -name "$executable" -print0)
  if [[ ${#matches[@]} -ne 1 || ! -x ${matches[0]} ]]; then
    echo "Expected one executable named $executable in $package_dir." >&2
    exit 1
  fi
  install -m 0755 -- "${matches[0]}" "$STAGE/bin/$executable"
}

launcher_stage=$(package_stage fire4nix-launcher)
wpe_stage=$(package_stage wpewebkit)
glib_networking_stage=$(package_stage glib-networking)

copy_tree "$launcher_stage/storage/Fire4Nix" "$STAGE"
copy_tree "$wpe_stage/storage/Fire4Nix" "$STAGE"
copy_tree "$wpe_stage/usr/share" "$STAGE/share"
[[ -s "$FIRE4NIX_ROOT/ui/home.html" ]] || {
  echo "Fire4Nix home page is missing: $FIRE4NIX_ROOT/ui/home.html" >&2
  exit 1
}
copy_tree "$FIRE4NIX_ROOT/ui" "$STAGE/ui"

while IFS= read -r -d '' library_dir; do
  copy_shared_objects "$library_dir"
done < <(find "$INSTALL_ROOT" -mindepth 3 -maxdepth 3 -type d -path '*/usr/lib' -print0)

glib_modules=$(find "$glib_networking_stage/usr/lib" \( -type f -o -type l \) -name libgiognutls.so -print -quit)
[[ -n "$glib_modules" ]] || {
  echo "GnuTLS GIO module missing from glib-networking stage." >&2
  exit 1
}
copy_tree "$(dirname -- "$glib_modules")" "$STAGE/lib/gio/modules"

copy_executable "$(package_stage bubblewrap)" bwrap
copy_executable "$(package_stage xdg-dbus-proxy)" xdg-dbus-proxy

wrapper="$launcher_stage/usr/bin/fire4nix-browser"
[[ -x "$wrapper" ]] || {
  echo "Fire4Nix runtime wrapper missing from launcher package." >&2
  exit 1
}
install -m 0755 -- "$wrapper" "$STAGE/bin/fire4nix-browser"

for required in \
  "$STAGE/bin/fire4nix-launcher" \
  "$STAGE/bin/fire4nix-browser" \
  "$STAGE/bin/bwrap" \
  "$STAGE/bin/xdg-dbus-proxy" \
  "$STAGE/libexec/WPEWebProcess" \
  "$STAGE/libexec/WPENetworkProcess" \
  "$STAGE/libexec/WPEGPUProcess"; do
  [[ -x "$required" ]] || {
    echo "Required executable missing from runtime bundle: $required" >&2
    exit 1
  }
done

[[ -s "$STAGE/ui/home.html" ]] || {
  echo "Required Fire4Nix home page missing from runtime bundle." >&2
  exit 1
}

for library in libWPEWebKit-2.0.so libWPEPlatform-2.0.so; do
  find "$STAGE/lib" -name "$library*" -print -quit | grep -q . || {
    echo "Required WPE library missing from runtime bundle: $library" >&2
    exit 1
  }
done

[[ -f "$STAGE/lib/gio/modules/libgiognutls.so" ]] || {
  echo "GnuTLS GIO module missing from runtime bundle." >&2
  exit 1
}

while IFS= read -r -d '' link; do
  target=$(readlink -- "$link")
  case "$target" in
    /*|..|../*|*/../*|*/..)
      echo "Unsafe runtime symlink: $link -> $target" >&2
      exit 1
      ;;
  esac
done < <(find "$STAGE" -type l -print0)

# Flatten vetted relative symlinks so the device installer only needs to
# accept regular files and directories; archive links are rejected there.
tar --dereference --sort=name --mtime='UTC 1970-01-01' --owner=0 --group=0 --numeric-owner \
  --directory="$TEMP_ROOT" --create --file=- Fire4Nix \
  | gzip --no-name > "$TEMP_ARCHIVE"
mv -- "$TEMP_ARCHIVE" "$OUTPUT_DIR/$OUTPUT_NAME"

printf 'RUNTIME_BUNDLE=%s\n' "$OUTPUT_DIR/$OUTPUT_NAME"
printf 'RUNTIME_BUNDLE_VALIDATION=PASS\n'
