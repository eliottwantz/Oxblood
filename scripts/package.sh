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
BIN=$OUT/oxblood
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
# What's in the program has to be what the scripts go by.
grep -q "^pub const VERSION: str = \"$VERSION\"" src/account.blood || { echo "package: VERSION in src/account.blood isn't $VERSION, the one in package.blood" >&2; exit 1; }
ID=$(sed -n 's/^pub const BUNDLE_ID: str = "\(.*\)"/\1/p' src/updates.blood)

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

blood build --release -o "$BIN"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Oxblood"
cp assets/icon.icns "$APP/Contents/Resources/icon.icns"
cp assets/pierre-icons/LICENSE.md "$APP/Contents/Resources/pierre-icons-license.md"
MIN=$(otool -l "$BIN" | awk '/minos/ {print $2; exit}')
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Oxblood</string>
  <key>CFBundleDisplayName</key><string>Oxblood</string>
  <key>CFBundleIdentifier</key><string>$ID</string>
  <key>CFBundleExecutable</key><string>Oxblood</string>
  <key>CFBundleIconFile</key><string>icon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>$MIN</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>CFBundleURLTypes</key><array><dict>
    <key>CFBundleURLName</key><string>$ID</string>
    <key>CFBundleTypeRole</key><string>Viewer</string>
    <key>CFBundleURLSchemes</key><array><string>oxblood</string></array>
  </dict></array>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict></plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null
# Only an app that's told where its updates are has Sparkle. Any other would replace itself with the released one.
if [[ -n ${OXBLOOD_FEED:-} ]]; then
  scripts/sparkle.sh --into "$APP"
  # It looks every hour, and never takes a list or an app that isn't signed with the key.
  for entry in "SUFeedURL string $OXBLOOD_FEED" "SUPublicEDKey string ${OXBLOOD_FEED_KEY:-$(<assets/update-key.pub)}" "SUEnableAutomaticChecks bool true" \
    "SUScheduledCheckInterval integer 3600" "SURequireSignedFeed bool true" "SUVerifyUpdateBeforeExtraction bool true" "SUSignedFeedFailureExpirationInterval integer 0"; do
    /usr/libexec/PlistBuddy -c "Add :$entry" "$APP/Contents/Info.plist"
  done
  scripts/sparkle.sh --sign "$APP" --sign -
fi
codesign --force --sign - "$APP"
echo "Built $APP"
if $INSTALL; then
  rm -rf /Applications/Oxblood.app
  cp -R "$APP" /Applications/
  echo "Installed /Applications/Oxblood.app"
fi
