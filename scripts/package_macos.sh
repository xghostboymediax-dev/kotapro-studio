#!/usr/bin/env bash
# Package KotaPro Studio as a Mac setup wizard (.pkg) and drag-to-Applications disk image (.dmg).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
VERSION="${KOTAPRO_VERSION:-1.0.0}"
RELEASE_DIR="$ROOT/build/macos/Build/Products/Release"
APP_PATH=""

for candidate in "KotaPro Studio.app" "kotapro.app"; do
  if [[ -d "$RELEASE_DIR/$candidate" ]]; then
    APP_PATH="$RELEASE_DIR/$candidate"
    break
  fi
done

if [[ -z "$APP_PATH" ]]; then
  echo "Missing KotaPro Studio.app in $RELEASE_DIR. Run: flutter build macos --release" >&2
  exit 1
fi

mkdir -p "$DIST"
rm -rf "$DIST/macos-pkg" "$DIST/macos-dmg"
mkdir -p "$DIST/macos-pkg/root/Applications" "$DIST/macos-pkg/scripts" "$DIST/macos-dmg"

cp -R "$APP_PATH" "$DIST/macos-pkg/root/Applications/KotaPro Studio.app"
cp "$ROOT/installer/macos/scripts/preinstall" "$DIST/macos-pkg/scripts/preinstall"
chmod +x "$DIST/macos-pkg/scripts/preinstall" "$ROOT/installer/macos/scripts/preinstall"
pkgbuild \
  --root "$DIST/macos-pkg/root" \
  --scripts "$DIST/macos-pkg/scripts" \
  --identifier studio.kotapro.studio \
  --version "$VERSION" \
  --install-location / \
  "$DIST/macos-pkg/KotaProStudio-component.pkg"

cp "$ROOT/assets/legal/eula.txt" "$ROOT/installer/macos/license.txt"

productbuild \
  --distribution "$ROOT/installer/macos/Distribution.xml" \
  --package-path "$DIST/macos-pkg" \
  --resources "$ROOT/installer/macos" \
  "$DIST/KotaPro-Studio.pkg"

cp -R "$APP_PATH" "$DIST/macos-dmg/KotaPro Studio.app"
ln -s /Applications "$DIST/macos-dmg/Applications"
hdiutil create \
  -volname "KotaPro Studio" \
  -srcfolder "$DIST/macos-dmg" \
  -ov \
  -format UDZO \
  "$DIST/KotaPro-Studio.dmg"

echo "Wrote $DIST/KotaPro-Studio.pkg"
echo "Wrote $DIST/KotaPro-Studio.dmg"
