#!/bin/sh
# Read-only inventory check for a ROCKNIX AArch64 sysroot.
# Usage: sh check-wpe-sysroot.sh /absolute/path/to/sysroot
# This checks presence only; it does not prove ABI compatibility or successful linking.

set -eu

SYSROOT=${1:-}
if [ -z "$SYSROOT" ] || [ ! -d "$SYSROOT/usr" ]; then
  echo "Usage: $0 /absolute/path/to/sysroot" >&2
  exit 2
fi

ROOT="$SYSROOT/usr"
missing=0

has_file() {
  pattern=$1
  description=$2
  if find "$ROOT/include" "$ROOT/lib" "$ROOT/libexec" "$ROOT/share" "$ROOT/bin" -name "$pattern" -print -quit 2>/dev/null | grep -q .; then
    printf 'OK      %s\n' "$description"
  else
    printf 'MISSING %s (pattern: %s)\n' "$description" "$pattern"
    missing=$((missing + 1))
  fi
}

echo "=== WPE/WebKit ARM64 sysroot presence check ==="
echo "SYSROOT=$SYSROOT"
echo

echo "-- Headers --"
has_file 'glib.h' 'GLib'
has_file 'gio.h' 'GIO'
has_file 'ft2build.h' 'FreeType'
has_file 'hb.h' 'HarfBuzz'
has_file 'hb-icu.h' 'HarfBuzz ICU'
has_file 'utypes.h' 'ICU'
has_file 'parser.h' 'LibXml2'
has_file 'soup.h' 'libsoup 3'
has_file 'libpsl.h' 'libpsl'
has_file 'sqlite3.h' 'SQLite'
has_file 'nghttp2.h' 'nghttp2'
has_file 'libtasn1.h' 'libtasn1'
has_file 'seccomp.h' 'libseccomp'
has_file 'egl.h' 'EGL'
has_file 'xf86drm.h' 'libdrm'
has_file 'gbm.h' 'GBM'
has_file 'wayland-client.h' 'Wayland client'
has_file 'xkbcommon.h' 'xkbcommon'
has_file 'atk.h' 'ATK'
has_file 'xslt.h' 'LibXslt'
has_file 'lcms2.h' 'Little CMS'
has_file 'gcrypt.h' 'libgcrypt'
has_file 'gpg-error.h' 'libgpg-error'
has_file 'epoxy.h' 'libepoxy'
has_file 'demux.h' 'WebP demux'
has_file 'jpeglib.h' 'JPEG'
has_file 'png.h' 'PNG'
has_file 'zlib.h' 'zlib'

echo
echo "-- Libraries --"
has_file 'libglib-2.0.so*' 'libglib'
has_file 'libgio-2.0.so*' 'libgio'
has_file 'libfreetype.so*' 'FreeType'
has_file 'libWPEWebKit-2.0.so*' 'WPE WebKit engine'
has_file 'libWPEPlatform-2.0.so*' 'WPEPlatform'
has_file 'WPEWebProcess' 'WPEWebProcess'
has_file 'WPENetworkProcess' 'WPENetworkProcess'
has_file 'WPEGPUProcess' 'WPEGPUProcess'
has_file 'libgiognutls.so*' 'GIO GnuTLS module'
has_file 'libharfbuzz.so*' 'HarfBuzz'
has_file 'libicuuc.so*' 'ICU uc'
has_file 'libicui18n.so*' 'ICU i18n'
has_file 'libicudata.so*' 'ICU data'
has_file 'libxml2.so*' 'LibXml2'
has_file 'libsoup-3.0.so*' 'libsoup 3'
has_file 'libpsl.so*' 'libpsl'
has_file 'libsqlite3.so*' 'SQLite'
has_file 'libnghttp2.so*' 'nghttp2'
has_file 'libtasn1.so*' 'libtasn1'
has_file 'libgcrypt.so*' 'libgcrypt'
has_file 'libgpg-error.a' 'libgpg-error static archive'
has_file 'libepoxy.so*' 'libepoxy'
has_file 'libwebpdemux.so*' 'WebP demux'
has_file 'libseccomp.so*' 'libseccomp'
has_file 'libdrm.so*' 'libdrm'
has_file 'libgbm.so*' 'GBM'
has_file 'libmali.so*' 'Mali runtime'
has_file 'libmali-hook.so*' 'Mali hook'
has_file 'libwayland-client.so*' 'Wayland client'
has_file 'libwayland-egl.so*' 'Wayland EGL'
has_file 'libxkbcommon.so*' 'xkbcommon'
has_file 'libatk-1.0.so*' 'ATK'
has_file 'libatk-bridge-2.0.so*' 'ATK bridge'
has_file 'libxslt.so*' 'LibXslt'
has_file 'liblcms2.so*' 'Little CMS'
has_file 'libjpeg.so*' 'JPEG'
has_file 'libpng16.a' 'PNG static archive'
has_file 'libEGL.so*' 'EGL'
has_file 'libGLESv2.so*' 'OpenGL ES'

echo
echo "-- pkg-config / helper metadata --"
has_file 'glib-2.0.pc' 'glib-2.0.pc'
has_file 'gio-2.0.pc' 'gio-2.0.pc'
has_file 'gio-unix-2.0.pc' 'gio-unix-2.0.pc'
has_file 'freetype2.pc' 'freetype2.pc'
has_file 'wpe-webkit-2.0.pc' 'wpe-webkit-2.0.pc'
has_file 'wpe-platform-2.0.pc' 'wpe-platform-2.0.pc'
has_file 'wpe-platform-wayland-2.0.pc' 'wpe-platform-wayland-2.0.pc'
has_file 'harfbuzz-icu.pc' 'harfbuzz-icu.pc'
has_file 'icu-uc.pc' 'icu-uc.pc'
has_file 'icu-i18n.pc' 'icu-i18n.pc'
has_file 'libxml-2.0.pc' 'libxml-2.0.pc'
has_file 'libsoup-3.0.pc' 'libsoup-3.0.pc'
has_file 'libpsl.pc' 'libpsl.pc'
has_file 'sqlite3.pc' 'sqlite3.pc'
has_file 'libnghttp2.pc' 'libnghttp2.pc'
has_file 'libtasn1.pc' 'libtasn1.pc'
has_file 'libgcrypt-config' 'libgcrypt-config'
has_file 'wayland-protocols.pc' 'wayland-protocols.pc'
has_file 'wayland-client.pc' 'wayland-client.pc'
has_file 'xkbcommon.pc' 'xkbcommon.pc'
has_file 'libdrm.pc' 'libdrm.pc'
has_file 'gbm.pc' 'gbm.pc'
has_file 'atk.pc' 'atk.pc'
has_file 'atk-bridge-2.0.pc' 'atk-bridge-2.0.pc'
has_file 'libxslt.pc' 'libxslt.pc'
has_file 'lcms2.pc' 'lcms2.pc'
has_file 'libseccomp.pc' 'libseccomp.pc'
has_file 'libepoxy.pc' 'libepoxy.pc'
has_file 'libjpeg.pc' 'libjpeg.pc'
has_file 'libpng16.pc' 'libpng16.pc'
has_file 'libwebpdemux.pc' 'libwebpdemux.pc'
has_file 'wayland-egl.pc' 'wayland-egl.pc'
has_file 'libgcrypt.pc' 'libgcrypt.pc'

echo
if [ "$missing" -eq 0 ]; then
  echo "PRESENCE_CHECK=PASS"
  echo "Note: this does not validate ELF architecture, symbol versions, linkability, runtime module loading, TLS, or WPE configuration."
else
  echo "PRESENCE_CHECK=INCOMPLETE"
  echo "Missing entries: $missing"
  echo "Do not start the WPE build until each missing item is explained or supplied."
fi

# A missing optional .pc file is not always fatal; this inventory is deliberately
# conservative. Review each CMake/Meson detector and confirm the actual link test.
exit 0
