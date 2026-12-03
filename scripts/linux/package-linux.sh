#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE_DIR="${1:-$ROOT/apps/client/build/linux/x64/release/bundle}"
OUT_DIR="${2:-$ROOT/artifacts/linux/release}"
VERSION="${3:-$(awk -F': ' '$1 == "version" { split($2, parts, "+"); print parts[1]; exit }' "$ROOT/apps/client/pubspec.yaml")}"
DEB_ARCH="${4:-amd64}"
WORK="${RUNNER_TEMP:-$ROOT}/droply-linux-package-work"
ICON_SOURCE="$ROOT/assets/branding/droply-icon.png"
LOGO_SOURCE="$ROOT/assets/branding/droply-logo.png"

fail() { echo "ERROR: $*" >&2; exit 1; }

for tool in dpkg-deb ldd tar sha256sum curl desktop-file-validate xvfb-run timeout mksquashfs convert identify; do
  command -v "$tool" >/dev/null 2>&1 || fail "Required tool not found: $tool"
done
[[ -d "$BUNDLE_DIR" ]] || fail "Flutter Linux bundle not found: $BUNDLE_DIR"
[[ -x "$BUNDLE_DIR/droply_app" ]] || fail "droply_app is missing or not executable."
[[ -s "$ICON_SOURCE" ]] || fail "Linux icon source is missing: $ICON_SOURCE"
[[ -s "$LOGO_SOURCE" ]] || fail "Linux logo source is missing: $LOGO_SOURCE"
[[ -s "$ROOT/LICENSE-MIT" && -s "$ROOT/LICENSE-APACHE" ]] || fail "Project license files are missing."
[[ -n "$VERSION" ]] || fail "Could not read application version from pubspec.yaml."

BRIDGE_SO="$(find "$BUNDLE_DIR/lib" -maxdepth 1 -type f -name 'libdroply_bridge.so' -print -quit)"
[[ -n "$BRIDGE_SO" ]] || fail "libdroply_bridge.so was not bundled. Refusing to publish an incomplete Flutter/Rust app."

mkdir -p "$OUT_DIR" "$WORK"
rm -rf "$WORK/portable" "$WORK/deb-root" "$WORK/AppDir" "$WORK/tools" "$WORK/appimage-extracted"
mkdir -p "$WORK/tools"

ICON_192="$WORK/droply-192.png"
convert "$ICON_SOURCE" -thumbnail 192x192 -background none -gravity center -extent 192x192 -strip "$ICON_192"
[[ "$(identify -format '%wx%h' "$ICON_192")" == "192x192" ]] || fail "Generated Linux application icon is not exactly 192x192."

echo "== Checking ELF dependencies =="
ldd "$BUNDLE_DIR/droply_app" | tee "$OUT_DIR/ldd-droply_app.txt"
ldd "$BRIDGE_SO" | tee "$OUT_DIR/ldd-droply_bridge.txt"
if grep -q "not found" "$OUT_DIR/ldd-droply_app.txt" "$OUT_DIR/ldd-droply_bridge.txt"; then
  fail "Missing shared libraries detected; inspect the ldd reports."
fi

run_gui_smoke() {
  local label="$1"
  shift
  local log="$OUT_DIR/smoke-$label.log"
  local result=0

  echo "== GUI smoke test: $label (15 seconds) =="
  set +e
  NO_AT_BRIDGE=1 timeout --signal=TERM 15s xvfb-run -a "$@" >"$log" 2>&1
  result=$?
  set -e

  if [[ "$result" -eq 0 || "$result" -eq 124 || "$result" -eq 137 || "$result" -eq 143 ]]; then
    echo "Smoke test started without an immediate crash (exit $result)."
  else
    cat "$log" >&2
    fail "$label failed to start (exit $result)."
  fi
}

echo "== 10.6: TAR.GZ =="
PORTABLE_ROOT="$WORK/portable"
PORTABLE="$PORTABLE_ROOT/Droply"
mkdir -p "$PORTABLE"
cp -a "$BUNDLE_DIR/." "$PORTABLE/"
install -m 0644 "$ICON_SOURCE" "$PORTABLE/droply.png"
install -m 0644 "$LOGO_SOURCE" "$PORTABLE/droply-logo.png"
install -m 0644 "$ROOT/LICENSE-MIT" "$PORTABLE/LICENSE-MIT"
install -m 0644 "$ROOT/LICENSE-APACHE" "$PORTABLE/LICENSE-APACHE"
install -m 0644 "$ROOT/packaging/linux/README-LINUX.md" "$PORTABLE/README-LINUX.md"
cat > "$PORTABLE/run-droply.sh" <<'RUNNER'
#!/bin/sh
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
exec "$HERE/droply_app" "$@"
RUNNER
chmod 0755 "$PORTABLE/run-droply.sh"

TAR_FILE="$OUT_DIR/Droply-$VERSION-linux-x86_64.tar.gz"
tar -C "$PORTABLE_ROOT" -czf "$TAR_FILE" Droply
tar -tzf "$TAR_FILE" > "$WORK/tar-contents.txt"
grep -q '^Droply/droply_app$' "$WORK/tar-contents.txt" || fail "TAR.GZ does not contain the executable."
grep -q '^Droply/lib/libdroply_bridge.so$' "$WORK/tar-contents.txt" || fail "TAR.GZ does not contain the Rust bridge."
mkdir -p "$WORK/tar-test"
tar -xzf "$TAR_FILE" -C "$WORK/tar-test"
run_gui_smoke "tar" "$WORK/tar-test/Droply/run-droply.sh"

echo "== 10.7: DEB =="
DEB_ROOT="$WORK/deb-root"
mkdir -p "$DEB_ROOT/DEBIAN" "$DEB_ROOT/opt/droply"
mkdir -p "$DEB_ROOT/usr/bin" "$DEB_ROOT/usr/share/applications"
mkdir -p "$DEB_ROOT/usr/share/icons/hicolor/192x192/apps"
cp -a "$BUNDLE_DIR/." "$DEB_ROOT/opt/droply/"
install -m 0644 "$LOGO_SOURCE" "$DEB_ROOT/opt/droply/droply-logo.png"
install -m 0644 "$ROOT/LICENSE-MIT" "$DEB_ROOT/opt/droply/LICENSE-MIT"
install -m 0644 "$ROOT/LICENSE-APACHE" "$DEB_ROOT/opt/droply/LICENSE-APACHE"
cat > "$DEB_ROOT/usr/bin/droply" <<'LAUNCHER'
#!/bin/sh
exec /opt/droply/droply_app "$@"
LAUNCHER
chmod 0755 "$DEB_ROOT/usr/bin/droply"
install -m 0644 "$ROOT/packaging/linux/droply.desktop" "$DEB_ROOT/usr/share/applications/droply.desktop"
install -m 0644 "$ICON_192" "$DEB_ROOT/usr/share/icons/hicolor/192x192/apps/droply.png"
install -m 0644 "$ROOT/packaging/linux/README-LINUX.md" "$DEB_ROOT/opt/droply/README-LINUX.md"

cat > "$DEB_ROOT/DEBIAN/control" <<CONTROL
Package: droply
Version: $VERSION
Section: net
Priority: optional
Architecture: $DEB_ARCH
Maintainer: Droply Maintainers <308113158+dzstudio1@users.noreply.github.com>
Depends: libgtk-3-0, libblkid1, liblzma5, libstdc++6, libgcc-s1
Description: Cross-platform file transfer application
 Droply transfers files between Windows, Linux and Android devices.
CONTROL

DEB_FILE="$OUT_DIR/droply-${VERSION}_${DEB_ARCH}.deb"
dpkg-deb --build --root-owner-group "$DEB_ROOT" "$DEB_FILE"
dpkg-deb --info "$DEB_FILE"
dpkg-deb --contents "$DEB_FILE" > "$WORK/deb-contents.txt"
grep -q '/usr/bin/droply' "$WORK/deb-contents.txt" || fail "DEB launcher is missing."
grep -q 'libdroply_bridge.so' "$WORK/deb-contents.txt" || fail "DEB is missing the Rust bridge."
desktop-file-validate "$DEB_ROOT/usr/share/applications/droply.desktop"

echo "== Installing and testing DEB in the disposable CI runner =="
sudo apt-get install -y "$DEB_FILE"
run_gui_smoke "deb" droply
sudo apt-get remove -y droply

echo "== 10.8: AppImage =="
APPDIR="$WORK/AppDir"
mkdir -p "$APPDIR/usr/lib/droply" "$APPDIR/usr/share/applications"
mkdir -p "$APPDIR/usr/share/icons/hicolor/192x192/apps"
cp -a "$BUNDLE_DIR/." "$APPDIR/usr/lib/droply/"
install -m 0644 "$LOGO_SOURCE" "$APPDIR/usr/lib/droply/droply-logo.png"
install -m 0644 "$ROOT/LICENSE-MIT" "$APPDIR/usr/lib/droply/LICENSE-MIT"
install -m 0644 "$ROOT/LICENSE-APACHE" "$APPDIR/usr/lib/droply/LICENSE-APACHE"
install -m 0644 "$ICON_192" "$APPDIR/droply.png"
install -m 0644 "$ICON_192" "$APPDIR/usr/share/icons/hicolor/192x192/apps/droply.png"
sed 's/^Exec=droply$/Exec=AppRun/' "$ROOT/packaging/linux/droply.desktop" > "$APPDIR/droply.desktop"
cp "$APPDIR/droply.desktop" "$APPDIR/usr/share/applications/droply.desktop"
cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/sh
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
exec "$HERE/usr/lib/droply/droply_app" "$@"
APPRUN
chmod 0755 "$APPDIR/AppRun"
desktop-file-validate "$APPDIR/droply.desktop"

LINUXDEPLOY="$WORK/tools/linuxdeploy-x86_64.AppImage"
APPIMAGETOOL="$WORK/tools/appimagetool-x86_64.AppImage"
curl -fL --retry 3 --retry-delay 2 \
  "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage" \
  -o "$LINUXDEPLOY"
curl -fL --retry 3 --retry-delay 2 \
  "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage" \
  -o "$APPIMAGETOOL"
chmod 0755 "$LINUXDEPLOY" "$APPIMAGETOOL"

BRIDGE_IN_APPDIR="$APPDIR/usr/lib/droply/lib/libdroply_bridge.so"
[[ -s "$BRIDGE_IN_APPDIR" ]] || fail "Rust bridge was not copied into AppDir."
export APPIMAGE_EXTRACT_AND_RUN=1
"$LINUXDEPLOY" --appdir "$APPDIR" \
  --executable "$APPDIR/usr/lib/droply/droply_app" \
  --library "$BRIDGE_IN_APPDIR" \
  --desktop-file "$APPDIR/usr/share/applications/droply.desktop" \
  --icon-file "$APPDIR/usr/share/icons/hicolor/192x192/apps/droply.png"

APPIMAGE_FILE="$OUT_DIR/Droply-$VERSION-linux-x86_64.AppImage"
ARCH=x86_64 "$APPIMAGETOOL" "$APPDIR" "$APPIMAGE_FILE"
chmod 0755 "$APPIMAGE_FILE"

mkdir -p "$WORK/appimage-extracted"
(
  cd "$WORK/appimage-extracted"
  APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGE_FILE" --appimage-extract >/dev/null
)
[[ -x "$WORK/appimage-extracted/squashfs-root/AppRun" ]] || fail "AppImage extraction did not produce AppRun."
[[ -s "$WORK/appimage-extracted/squashfs-root/usr/lib/droply/lib/libdroply_bridge.so" ]] || fail "AppImage is missing the Rust bridge."
run_gui_smoke "appimage" "$APPIMAGE_FILE"

echo "== 10.10: checksums and package inventory =="
(
  cd "$OUT_DIR"
  sha256sum "$(basename "$TAR_FILE")" \
    "$(basename "$DEB_FILE")" \
    "$(basename "$APPIMAGE_FILE")" > SHA256SUMS.txt
)
ls -lh "$TAR_FILE" "$DEB_FILE" "$APPIMAGE_FILE" "$OUT_DIR/SHA256SUMS.txt"
echo "All three Linux package files were generated and passed the configured smoke checks."
