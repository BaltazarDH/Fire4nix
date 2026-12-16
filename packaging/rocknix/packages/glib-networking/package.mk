# SPDX-License-Identifier: LGPL-2.1-or-later
# Fire4Nix experimental dependency recipe for ROCKNIX RK3326/AArch64.

PKG_NAME="glib-networking"
PKG_VERSION="2.90.1"
PKG_SHA256="ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a"
PKG_LICENSE="LGPL-2.1-or-later"
PKG_SITE="https://gitlab.gnome.org/GNOME/glib-networking"
PKG_URL="https://download.gnome.org/sources/glib-networking/2.90/glib-networking-${PKG_VERSION}.tar.xz"
PKG_DEPENDS_TARGET="meson:host ninja:host gcc:host glib gnutls"
PKG_LONGDESC="GIO modules for network protocols and TLS."
PKG_TOOLCHAIN="meson"

PKG_MESON_OPTS_TARGET="-Dgnutls=enabled \
                       -Dopenssl=disabled \
                       -Denvironment_proxy=disabled \
                       -Dlibproxy=disabled \
                       -Dgnome_proxy=disabled \
                       -Dtests=false \
                       -Dinstalled_tests=false"
