#!/usr/bin/env bash
# Builds build/Oxblood.app, signed for this Mac only. `--install` also copies it to /Applications.
# `--out DIR` builds DIR/Oxblood.app instead: release.sh signs that one.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build
INSTALL=false
case "${1:-}" in
  "") ;;
  --install) INSTALL=true ;;
  --out) OUT=${2:?--out needs a folder} ;;
  *) echo "usage: scripts/package.sh [--install | --out DIR]" >&2; exit 2 ;;
esac
APP=$OUT/Oxblood.app
FEED=https://github.com/eliottwantz/Oxblood/releases/latest/download/appcast.xml
KEY_FILE=assets/sparkle-public-key.txt
BIN=$OUT/oxblood
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
grep -q "^pub const VERSION: str = \"$VERSION\"" src/account.blood || { echo "package: VERSION in src/account.blood isn't $VERSION, the one in package.blood" >&2; exit 1; }

mkdir -p build "$OUT"
if [[ ! -f assets/icon.icns ]]; then
  set_dir=build/icon.iconset
  mkdir -p assets "$set_dir"
  swift scripts/icon.swift build/icon.png
  for s in 16 32 128 256 512; do
    sips -z $s $s build/icon.png --out "$set_dir/icon_${s}x${s}.png" >/dev/null
    sips -z $((s * 2)) $((s * 2)) build/icon.png --out "$set_dir/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$set_dir" -o assets/icon.icns
fi

SPARKLE=$(scripts/sparkle.sh)
blood build --release -o "$BIN"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$BIN" "$APP/Contents/MacOS/Oxblood"
cp assets/icon.icns "$APP/Contents/Resources/icon.icns"
cp assets/pierre-icons/LICENSE.md "$APP/Contents/Resources/pierre-icons-license.md"
# Sparkle installs updates. Its helpers for sandboxed apps, and what's only for building with it, stay out.
FRAMEWORK=$APP/Contents/Frameworks/Sparkle.framework
ditto "$SPARKLE/Sparkle.framework" "$FRAMEWORK"
rm -rf "$FRAMEWORK"/{XPCServices,Headers,PrivateHeaders,Modules} "$FRAMEWORK"/Versions/B/{XPCServices,Headers,PrivateHeaders,Modules}
cp "$SPARKLE/LICENSE" "$APP/Contents/Resources/sparkle-license.txt"
# Without a key to check updates with, the app only tells about them. See scripts/release-key.sh.
UPDATES=
if [[ -s $KEY_FILE ]]; then
  UPDATES="<key>SUFeedURL</key><string>$FEED</string><key>SUPublicEDKey</key><string>$(tr -d '[:space:]' < "$KEY_FILE")</string>"
fi
MIN=$(otool -l "$BIN" | awk '/minos/ {print $2; exit}')
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Oxblood</string>
  <key>CFBundleDisplayName</key><string>Oxblood</string>
  <key>CFBundleIdentifier</key><string>com.develiott.Oxblood</string>
  <key>CFBundleExecutable</key><string>Oxblood</string>
  <key>CFBundleIconFile</key><string>icon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>$MIN</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>CFBundleURLTypes</key><array><dict>
    <key>CFBundleURLName</key><string>com.develiott.Oxblood</string>
    <key>CFBundleTypeRole</key><string>Viewer</string>
    <key>CFBundleURLSchemes</key><array><string>oxblood</string></array>
  </dict></array>
  <key>SUEnableAutomaticChecks</key><false/>
  $UPDATES
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict></plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null
scripts/sign.sh "$APP" --sign -
echo "Built $APP"
if $INSTALL; then
  rm -rf /Applications/Oxblood.app
  cp -R "$APP" /Applications/
  echo "Installed /Applications/Oxblood.app"
fi
