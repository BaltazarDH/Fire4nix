# SPDX-License-Identifier: LGPL-2.0-or-later
# Fire4Nix experimental dependency recipe for ROCKNIX RK3326/AArch64.

PKG_NAME="libsoup"
PKG_VERSION="3.8.2"
PKG_SHA256="9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570"
PKG_LICENSE="LGPL-2.0-or-later"
PKG_SITE="https://libsoup.org/"
PKG_URL="https://download.gnome.org/sources/libsoup/3.8/libsoup-${PKG_VERSION}.tar.xz"
PKG_DEPENDS_TARGET="meson:host ninja:host gcc:host glib nghttp2 sqlite libpsl zlib glib-networking"
PKG_LONGDESC="An HTTP client/server library for GNOME applications."
PKG_TOOLCHAIN="meson"

# tls_check=false only skips Meson's configure-time execution test. It does not
# disable TLS. glib-networking is a mandatory runtime dependency and its GIO
# TLS module must be staged and loaded by the Fire4Nix launcher.
PKG_MESON_OPTS_TARGET="-Dtls_check=false \
                       -Dbrotli=disabled \
                       -Dzstd=disabled \
                       -Dgssapi=disabled \
                       -Dntlm=disabled \
                       -Dsysprof=disabled \
                       -Dintrospection=disabled \
                       -Dvapi=disabled \
                       -Ddocs=disabled \
                       -Ddoc_tests=false \
                       -Dtests=false \
                       -Dinstalled_tests=false \
                       -Dautobahn=disabled \
                       -Dfuzzing=disabled"
