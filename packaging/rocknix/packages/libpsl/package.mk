# SPDX-License-Identifier: MIT
# Fire4Nix experimental dependency recipe for ROCKNIX RK3326/AArch64.

PKG_NAME="libpsl"
PKG_VERSION="0.23.3"
PKG_SHA256="93941f85a1e7bd593fa94f299233cb5dfc91cd144fd9a78a6ceb75001c5b03be"
PKG_LICENSE="MIT BSD-3-Clause"
PKG_SITE="https://github.com/rockdaboot/libpsl"
PKG_URL="https://github.com/rockdaboot/libpsl/releases/download/${PKG_VERSION}/libpsl-${PKG_VERSION}.tar.gz"
PKG_DEPENDS_TARGET="meson:host ninja:host gcc:host icu"
PKG_LONGDESC="A library for the Public Suffix List."
PKG_TOOLCHAIN="meson"

PKG_MESON_OPTS_TARGET="-Druntime=libicu \
                       -Dbuiltin=true \
                       -Ddocs=false \
                       -Dtests=false"
