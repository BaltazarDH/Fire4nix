# SPDX-License-Identifier: LGPL-2.1-or-later
# Fire4Nix experimental dependency recipe for ROCKNIX RK3326/AArch64.

PKG_NAME="libtasn1"
PKG_VERSION="4.21.0"
PKG_SHA256="1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87"
PKG_LICENSE="LGPL-2.1-or-later"
PKG_SITE="https://www.gnu.org/software/libtasn1/"
PKG_URL="https://ftp.gnu.org/gnu/libtasn1/libtasn1-${PKG_VERSION}.tar.gz"
PKG_DEPENDS_TARGET="autotools:host gcc:host"
PKG_LONGDESC="A library for ASN.1 and DER encoding and decoding."
PKG_TOOLCHAIN="autotools"

PKG_CONFIGURE_OPTS_TARGET="--disable-static \
                           --enable-shared \
                           --disable-doc"
