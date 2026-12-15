# SPDX-License-Identifier: GPL-2.0-only
# Fire4Nix project override: export libseccomp development files to sysroot.

. ${ROOT}/packages/security/libseccomp/package.mk

# The global package is runtime-only for addon usage. WPE's Bubblewrap sandbox
# configuration requires libseccomp headers and library at CMake configure time.
PKG_BUILD_FLAGS="${PKG_BUILD_FLAGS//-sysroot/}"
