#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE_DIR="${1:-$ROOT/apps/client/build/linux/x64/release/bundle}"
OUT_DIR="${2:-$ROOT/artifacts/linux/release}"
VERSION="${3:-$(sed -n 's/^version: *\\([^+ ]*\\).*/\\1/p' "$ROOT/apps/client/pubspec.yaml" | head -n1)}"
DEB_ARCH="${4:-amd64}"
WORK="$ROOT/.linux-package-work"
ICON_SOURCE="$ROOT/apps/client/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"

fail() { echo "ERRO: $*" >&2; exit 1; }
[[ -d "$BUNDLE_DIR" ]] || fail "bundle Flutter não encontrado: $BUNDLE_DIR"
[[ -x "$BUNDLE_DIR/droply_app" ]] || fail "executável droply_app ausente ou sem permissão."
[[ -s "$ICON_SOURCE" ]] || fail "ícone de origem ausente: $ICON_SOURCE"
[[ -n "$VERSION" ]] || fail "não foi possível obter a versão de pubspec.yaml."
command -v dpkg-deb >/dev/null || fail "dpkg-deb não está instalado."
command -v ldd >/dev/null || fail "ldd não está disponível."

BRIDGE_SO="$(find "$BUNDLE_DIR/lib" -maxdepth 1 -type f -name 'libdroply_bridge.so' -print -quit)"
[[ -n "$BRIDGE_SO" ]] || fail "libdroply_bridge.so não foi encontrada no bundle; a integração Rust/FFI não foi empacotada."

mkdir -p "$OUT_DIR" "$WORK"
rm -rf "$WORK/portable" "$WORK/deb-root" "$WORK/AppDir" "$WORK/tools"
mkdir -p "$WORK/tools"

echo "== Verificando dependências dinâmicas =="
ldd "$BUNDLE_DIR/droply_app" | tee "$OUT_DIR/ldd-droply_app.txt"
ldd "$BRIDGE_SO" | tee "$OUT_DIR/ldd-droply_bridge.txt"
if grep -q "not found" "$OUT_DIR/ldd-droply_app.txt" "$OUT_DIR/ldd-droply_bridge.txt"; then
  fail "há bibliotecas não encontradas; consulte os relatórios ldd."
fi

echo "== 10.6: TAR.GZ =="
PORTABLE="$WORK/portable/Droply"
mkdir -p "$PORTABLE"
cp -a "$BUNDLE_DIR/." "$PORTABLE/"
install -m 0644 "$ICON_SOURCE" "$PORTABLE/droply.png"
install -m 0644 "$ROOT/packaging/linux/README-LINUX.md" "$PORTABLE/README-LINUX.md"
cat > "$PORTABLE/run-droply.sh" <<'RUNNER'
#!/bin/sh
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
exec "$HERE/droply_app" "$@"
RUNNER
chmod 0755 "$PORTABLE/run-droply.sh"
tar -C "$WORK/portable" -czf "$OUT_DIR/Droply-$VERSION-linux-x86_64.tar.gz" Droply

echo "== 10.7: pacote DEB =="
DEB_ROOT="$WORK/deb-root"
mkdir -p "$DEB_ROOT/DEBIAN" "$DEB_ROOT/opt/droply"
mkdir -p "$DEB_ROOT/usr/bin" "$DEB_ROOT/usr/share/applications"
mkdir -p "$DEB_ROOT/usr/share/icons/hicolor/192x192/apps"
cp -a "$BUNDLE_DIR/." "$DEB_ROOT/opt/droply/"
cat > "$DEB_ROOT/usr/bin/droply" <<'LAUNCHER'
#!/bin/sh
exec /opt/droply/droply_app "$@"
LAUNCHER
chmod 0755 "$DEB_ROOT/usr/bin/droply"
install -m 0644 "$ROOT/packaging/linux/droply.desktop" "$DEB_ROOT/usr/share/applications/droply.desktop"
install -m 0644 "$ICON_SOURCE" "$DEB_ROOT/usr/share/icons/hicolor/192x192/apps/droply.png"
install -m 0644 "$ROOT/packaging/linux/README-LINUX.md" "$DEB_ROOT/opt/droply/README-LINUX.md"
cat > "$DEB_ROOT/DEBIAN/control" <<CONTROL
Package: droply
Version: $VERSION
Section: net
Priority: optional
Architecture: $DEB_ARCH
Maintainer: Droply Project
Depends: libgtk-3-0, libblkid1, liblzma5, libstdc++6, libgcc-s1
Description: Cross-platform file transfer application
 Droply transfers files between Windows, Linux and Android devices.
CONTROL
dpkg-deb --build --root-owner-group "$DEB_ROOT" "$OUT_DIR/droply_${VERSION}_${DEB_ARCH}.deb"
dpkg-deb --info "$OUT_DIR/droply_${VERSION}_${DEB_ARCH}.deb"

echo "== 10.8: AppImage =="
APPDIR="$WORK/AppDir"
mkdir -p "$APPDIR/usr/lib/droply" "$APPDIR/usr/bin"
mkdir -p "$APPDIR/usr/share/applications"
mkdir -p "$APPDIR/usr/share/icons/hicolor/192x192/apps"
cp -a "$BUNDLE_DIR/." "$APPDIR/usr/lib/droply/"
install -m 0644 "$ICON_SOURCE" "$APPDIR/droply.png"
install -m 0644 "$ICON_SOURCE" "$APPDIR/usr/share/icons/hicolor/192x192/apps/droply.png"
sed 's/^Exec=droply$/Exec=AppRun/' "$ROOT/packaging/linux/droply.desktop" > "$APPDIR/droply.desktop"
cp "$APPDIR/droply.desktop" "$APPDIR/usr/share/applications/droply.desktop"
cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/sh
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
exec "$HERE/usr/lib/droply/droply_app" "$@"
APPRUN
chmod 0755 "$APPDIR/AppRun"

LINUXDEPLOY="$WORK/tools/linuxdeploy-x86_64.AppImage"
APPIMAGETOOL="$WORK/tools/appimagetool-x86_64.AppImage"
curl -fL --retry 3 --retry-delay 2 \
  "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage" \
  -o "$LINUXDEPLOY"
curl -fL --retry 3 --retry-delay 2 \
  "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage" \
  -o "$APPIMAGETOOL"
chmod 0755 "$LINUXDEPLOY" "$APPIMAGETOOL"

BRIDGE_IN_APPDIR="$APPDIR/usr/lib/droply/lib/libdroply_bridge.so"
[[ -s "$BRIDGE_IN_APPDIR" ]] || fail "a biblioteca Rust FFI não foi copiada para o AppDir."
export APPIMAGE_EXTRACT_AND_RUN=1
"$LINUXDEPLOY" --appdir "$APPDIR" \
  --executable "$APPDIR/usr/lib/droply/droply_app" \
  --library "$BRIDGE_IN_APPDIR" \
  --desktop-file "$APPDIR/usr/share/applications/droply.desktop" \
  --icon-file "$APPDIR/usr/share/icons/hicolor/192x192/apps/droply.png"

"$APPIMAGETOOL" "$APPDIR" "$OUT_DIR/Droply-$VERSION-linux-x86_64.AppImage"
chmod 0755 "$OUT_DIR/Droply-$VERSION-linux-x86_64.AppImage"

echo "== 10.10: checksums e inventário =="
(
  cd "$OUT_DIR"
  sha256sum "Droply-$VERSION-linux-x86_64.tar.gz" \
    "droply_${VERSION}_${DEB_ARCH}.deb" \
    "Droply-$VERSION-linux-x86_64.AppImage" > SHA256SUMS.txt
)
ls -lh "$OUT_DIR"/*.tar.gz "$OUT_DIR"/*.deb "$OUT_DIR"/*.AppImage "$OUT_DIR/SHA256SUMS.txt"
echo "PACOTES LINUX GERADOS."
