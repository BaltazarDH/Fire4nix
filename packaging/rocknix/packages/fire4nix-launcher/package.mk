# SPDX-License-Identifier: MIT
# Experimental Fire4Nix WPEPlatform Wayland launcher package.

PKG_NAME="fire4nix-launcher"
PKG_VERSION="0.1.0"
PKG_LICENSE="MIT"
PKG_SITE="https://github.com/BaltazarDH/Fire4nix"
PKG_URL=""
PKG_DEPENDS_TARGET="toolchain wpewebkit"
PKG_LONGDESC="Minimal Fire4Nix browser launcher using the WPEPlatform API."
PKG_BUILD_FLAGS="-sysroot"
PKG_TOOLCHAIN="manual"

unpack() {
  mkdir -p "${PKG_BUILD}"
  cp -p "${PKG_DIR}/launcher/fire4nix-launcher.c" "${PKG_BUILD}/"
  cp -p "${PKG_DIR}/launcher/Makefile" "${PKG_BUILD}/"
  cp -p "${PKG_DIR}/launcher/fire4nix-browser.sh" "${PKG_BUILD}/"
}

make_target() {
  make -C "${PKG_BUILD}" \
    CC="${CC:-cc}" \
    PKG_CONFIG="${PKG_CONFIG:-pkg-config}" \
    CPPFLAGS="${CPPFLAGS:-}" \
    CFLAGS="${CFLAGS:-}" \
    LDFLAGS="${LDFLAGS:-}"
}

makeinstall_target() {
  make -C "${PKG_BUILD}" install DESTDIR="${INSTALL}" BINDIR=/storage/Fire4Nix/bin
  mkdir -p "${INSTALL}/usr/bin"
  install -m 0755 "${PKG_BUILD}/fire4nix-browser.sh" "${INSTALL}/usr/bin/fire4nix-browser"
}
