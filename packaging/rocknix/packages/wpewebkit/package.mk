# SPDX-License-Identifier: BSD-2-Clause
# Fire4Nix experimental WPE WebKit recipe for ROCKNIX RK3326/AArch64.
#
# First browser milestone: Wayland + Mali/GBM GPU process + Bubblewrap sandbox.
# Media playback/audio are deliberately disabled for the first low-RAM build.

PKG_NAME="wpewebkit"
PKG_VERSION="2.54.5"
PKG_SHA256="f9b8bad19d2873a5a433b2d69877319ad1d910cb10fce7d35e2ae8ac42f6f77c"
PKG_LICENSE="BSD-2-Clause"
PKG_SITE="https://wpewebkit.org/"
PKG_URL="https://wpewebkit.org/releases/wpewebkit-${PKG_VERSION}.tar.xz"
PKG_DEPENDS_TARGET="toolchain cmake:host ninja:host Python3:host bison:host flex:host \
                    glib freetype harfbuzz-icu icu libjpeg-turbo libepoxy libsoup libxkbcommon \
                    libxml2 libpng sqlite libwebp zlib libgcrypt libtasn1 \
                    libdrm mesa libmali wayland wayland-protocols atk at-spi2-atk \
                    libxslt lcms2 libseccomp bubblewrap xdg-dbus-proxy"
PKG_LONGDESC="WPE WebKit browser engine with WPEPlatform Wayland support."
PKG_TOOLCHAIN="cmake"

# BubblewrapSandboxChecks.cmake requires absolute runtime paths when cross-compiling.
# The deployment step must stage these exact binaries under /storage/Fire4Nix/bin.
PKG_CMAKE_OPTS_TARGET="-DPORT=WPE \
                       -DDEVELOPER_MODE=OFF \
                       -DENABLE_WPE_PLATFORM=ON \
                       -DENABLE_WPE_PLATFORM_WAYLAND=ON \
                       -DENABLE_WPE_PLATFORM_DRM=OFF \
                       -DENABLE_WPE_PLATFORM_HEADLESS=OFF \
                       -DENABLE_WPE_LEGACY_API=OFF \
                       -DENABLE_WPE_QT_API=OFF \
                       -DENABLE_GAMEPAD=ON \
                       -DENABLE_GPU_PROCESS=ON \
                       -DUSE_LIBDRM=ON \
                       -DUSE_GBM=ON \
                       -DUSE_VULKAN=OFF \
                       -DENABLE_BUBBLEWRAP_SANDBOX=ON \
                       -DBWRAP_EXECUTABLE=/storage/Fire4Nix/bin/bwrap \
                       -DDBUS_PROXY_EXECUTABLE=/storage/Fire4Nix/bin/xdg-dbus-proxy \
                       -DLIBEXEC_INSTALL_DIR=/storage/Fire4Nix/libexec \
                       -DUSE_ATK=ON \
                       -DENABLE_XSLT=ON \
                       -DUSE_LCMS=ON \
                       -DENABLE_DOCUMENTATION=OFF \
                       -DENABLE_INTROSPECTION=OFF \
                       -DENABLE_JOURNALD_LOG=OFF \
                       -DENABLE_SPEECH_SYNTHESIS=OFF \
                       -DUSE_FLITE=OFF \
                       -DENABLE_SPELLCHECK=OFF \
                       -DUSE_AVIF=OFF \
                       -DUSE_JPEGXL=OFF \
                       -DUSE_WOFF2=OFF \
                       -DUSE_LIBHYPHEN=OFF \
                       -DUSE_LIBBACKTRACE=OFF \
                       -DUSE_SYSPROF_CAPTURE=OFF \
                       -DUSE_SYSTEM_SYSPROF_CAPTURE=OFF \
                       -DUSE_SYSTEM_UNIFDEF=OFF \
                       -DUSE_GSTREAMER=OFF \
                       -DENABLE_VIDEO=OFF \
                       -DENABLE_WEB_AUDIO=OFF \
                       -DENABLE_WEB_CODECS=OFF \
                       -DENABLE_MEDIA_STREAM=OFF \
                       -DENABLE_MEDIA_RECORDER=OFF \
                       -DENABLE_MEDIA_SESSION=OFF \
                       -DENABLE_WEB_RTC=OFF \
                       -DENABLE_WEBXR=OFF \
                       -DENABLE_ENCRYPTED_MEDIA=OFF"
