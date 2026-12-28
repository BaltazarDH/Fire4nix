#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
BUILD_ROOT="$TMP/build"
INSTALL_ROOT="$BUILD_ROOT/install_pkg"
OUTPUT="$TMP/fire4nix-runtime.tar.gz"
BUNDLE="$TMP/unpacked"

make_stage() {
  mkdir -p "$INSTALL_ROOT/$1"
}

make_stage fire4nix-launcher-0.1.0/storage/Fire4Nix/bin
make_stage fire4nix-launcher-0.1.0/usr/bin
make_stage wpewebkit-2.54.5/storage/Fire4Nix/libexec
make_stage wpewebkit-2.54.5/usr/lib
make_stage wpewebkit-2.54.5/usr/share/wpewebkit
make_stage glib-networking-2.90.1/usr/lib/gio/modules
make_stage libsoup-3.8.2/usr/lib
make_stage libpsl-0.23.3/usr/lib
make_stage libtasn1-4.21.0/usr/lib
make_stage bubblewrap-0.11.2/usr/bin
make_stage xdg-dbus-proxy-0.1.7/usr/bin

cat > "$INSTALL_ROOT/fire4nix-launcher-0.1.0/storage/Fire4Nix/bin/fire4nix-launcher" <<'EOF'
#!/bin/sh
printf 'WPE_PLATFORM=%s\n' "$WPE_PLATFORM"
printf 'GIO_EXTRA_MODULES=%s\n' "$GIO_EXTRA_MODULES"
printf 'LD_LIBRARY_PATH=%s\n' "$LD_LIBRARY_PATH"
printf 'URL=%s\n' "${1:-}"
EOF
cp "$ROOT/packaging/rocknix/launcher/fire4nix-browser.sh" \
  "$INSTALL_ROOT/fire4nix-launcher-0.1.0/usr/bin/fire4nix-browser"
for process in WPEWebProcess WPENetworkProcess WPEGPUProcess; do
  printf '#!/bin/sh\nexit 0\n' > "$INSTALL_ROOT/wpewebkit-2.54.5/storage/Fire4Nix/libexec/$process"
done
for library in libWPEWebKit-2.0.so.1 libWPEPlatform-2.0.so.1 libwebkit-support.so.1; do
  : > "$INSTALL_ROOT/wpewebkit-2.54.5/usr/lib/$library"
done
ln -s libWPEWebKit-2.0.so.1 "$INSTALL_ROOT/wpewebkit-2.54.5/usr/lib/libWPEWebKit-2.0.so"
printf 'web resources\n' > "$INSTALL_ROOT/wpewebkit-2.54.5/usr/share/wpewebkit/resources.dat"
printf 'TLS module\n' > "$INSTALL_ROOT/glib-networking-2.90.1/usr/lib/gio/modules/libgiognutls.so"
for package in libsoup-3.8.2 libpsl-0.23.3 libtasn1-4.21.0; do
  : > "$INSTALL_ROOT/$package/usr/lib/lib${package%%-*}.so.1"
done
for executable in \
  "$INSTALL_ROOT/bubblewrap-0.11.2/usr/bin/bwrap" \
  "$INSTALL_ROOT/xdg-dbus-proxy-0.1.7/usr/bin/xdg-dbus-proxy"; do
  printf '#!/bin/sh\nexit 0\n' > "$executable"
  chmod 755 "$executable"
done
chmod 755 \
  "$INSTALL_ROOT/fire4nix-launcher-0.1.0/storage/Fire4Nix/bin/fire4nix-launcher" \
  "$INSTALL_ROOT/fire4nix-launcher-0.1.0/usr/bin/fire4nix-browser" \
  "$INSTALL_ROOT/wpewebkit-2.54.5/storage/Fire4Nix/libexec/"*

bash "$ROOT/packaging/rocknix/package-runtime.sh" "$BUILD_ROOT" "$OUTPUT" > "$TMP/output"
grep -q 'RUNTIME_BUNDLE_VALIDATION=PASS' "$TMP/output"
mkdir "$BUNDLE"
tar -xzf "$OUTPUT" -C "$BUNDLE"

for path in \
  Fire4Nix/bin/fire4nix-launcher \
  Fire4Nix/bin/fire4nix-browser \
  Fire4Nix/bin/bwrap \
  Fire4Nix/bin/xdg-dbus-proxy \
  Fire4Nix/libexec/WPEWebProcess \
  Fire4Nix/libexec/WPENetworkProcess \
  Fire4Nix/libexec/WPEGPUProcess \
  Fire4Nix/lib/libWPEWebKit-2.0.so.1 \
  Fire4Nix/lib/libWPEPlatform-2.0.so.1 \
  Fire4Nix/lib/gio/modules/libgiognutls.so \
  Fire4Nix/share/wpewebkit/resources.dat; do
  [ -f "$BUNDLE/$path" ] || {
    echo "Runtime bundle is missing $path" >&2
    exit 1
  }
done

test -s "$BUNDLE/Fire4Nix/ui/home.html"

WRAPPER="$BUNDLE/Fire4Nix/bin/fire4nix-browser"
if env -u XDG_RUNTIME_DIR -u WAYLAND_DISPLAY FIRE4NIX_ROOT="$BUNDLE/Fire4Nix" \
  sh "$WRAPPER" > "$TMP/no-wayland" 2>&1; then
  echo "Runtime wrapper accepted a launch outside a Wayland session." >&2
  exit 1
fi

python3 - "$WRAPPER" "$BUNDLE/Fire4Nix" "$TMP" <<'PY'
import os
import socket
import subprocess
import sys

wrapper, root, temporary = sys.argv[1:]
runtime = os.path.join(temporary, "runtime")
os.mkdir(runtime)
socket_path = os.path.join(runtime, "wayland-test")
server = socket.socket(socket.AF_UNIX)
server.bind(socket_path)
environment = os.environ.copy()
environment.update({
    "FIRE4NIX_ROOT": root,
    "XDG_RUNTIME_DIR": runtime,
    "WAYLAND_DISPLAY": "wayland-test",
    "GIO_EXTRA_MODULES": "/existing/gio/modules",
    "LD_LIBRARY_PATH": "/existing/lib",
})
try:
    output = subprocess.check_output(
        ["sh", wrapper, "https://example.org"],
        env=environment,
        text=True,
    )
finally:
    server.close()
    os.unlink(socket_path)
    os.rmdir(runtime)

expected = [
    "WPE_PLATFORM=wayland",
    f"GIO_EXTRA_MODULES={root}/lib/gio/modules:/existing/gio/modules",
    f"LD_LIBRARY_PATH={root}/lib:/existing/lib",
    "URL=https://example.org",
]
for value in expected:
    if value not in output:
        raise SystemExit(f"Runtime wrapper failed to configure WPE: {value}")
PY

if find "$BUNDLE/Fire4Nix/lib" \( -name 'libEGL.so*' -o -name 'libGLES*.so*' -o -name 'libwayland-*.so*' \) -print | grep -q .; then
  echo "Runtime bundle contains a ROCKNIX graphics library." >&2
  exit 1
fi

rm -f "$INSTALL_ROOT/glib-networking-2.90.1/usr/lib/gio/modules/libgiognutls.so"
if bash "$ROOT/packaging/rocknix/package-runtime.sh" "$BUILD_ROOT" "$TMP/should-not-exist.tar.gz" >/dev/null 2>&1; then
  echo "Runtime bundle succeeded without the GnuTLS GIO module." >&2
  exit 1
fi

echo "PASS: runtime bundle stages WPE, TLS and sandbox files without ROCKNIX graphics libraries"
