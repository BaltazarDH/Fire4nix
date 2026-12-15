# SPDX-License-Identifier: GPL-2.0-only
# Fire4Nix project override: export Wayland protocol metadata to sysroot.

. ${ROOT}/packages/wayland/wayland-protocols/package.mk

# The global package suppresses sysroot export. WPE's FindWaylandProtocols
# must discover the target protocol XML data and pkg-config metadata.
PKG_BUILD_FLAGS="${PKG_BUILD_FLAGS//-sysroot/}"
