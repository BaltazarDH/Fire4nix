# SPDX-License-Identifier: GPL-2.0-only
# Fire4Nix project override: export ICU development files to the ROCKNIX sysroot.

. ${ROOT}/packages/addons/addon-depends/icu/package.mk

# The addon-only recipe suppresses sysroot export. WPE requires ICU headers,
# shared libraries and pkg-config modules during its AArch64 cross-build.
PKG_BUILD_FLAGS="${PKG_BUILD_FLAGS//-sysroot/}"
