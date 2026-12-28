# SPDX-License-Identifier: GPL-2.0-or-later
# Fire4Nix project override: export HarfBuzz ICU development files to sysroot.

. ${ROOT}/packages/addons/addon-depends/chrome-depends/harfbuzz-icu/package.mk

# The Chrome addon variant suppresses sysroot export. WPE find_package(HarfBuzz
# COMPONENTS ICU) needs harfbuzz-icu.pc, headers and target libraries.
PKG_BUILD_FLAGS="${PKG_BUILD_FLAGS//-sysroot/}"
