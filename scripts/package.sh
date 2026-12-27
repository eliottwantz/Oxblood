#!/usr/bin/env bash
# Builds build/BloodyReview.app, signed for this Mac only. `--install` also copies it to /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/BloodyReview.app
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)

mkdir -p build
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

blood build --release -o build/bloody
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp build/bloody "$APP/Contents/MacOS/BloodyReview"
cp assets/icon.icns "$APP/Contents/Resources/icon.icns"
MIN=$(otool -l build/bloody | awk '/minos/ {print $2; exit}')
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>BloodyReview</string>
  <key>CFBundleDisplayName</key><string>BloodyReview</string>
  <key>CFBundleIdentifier</key><string>dev.bloodyreview.app</string>
  <key>CFBundleExecutable</key><string>BloodyReview</string>
  <key>CFBundleIconFile</key><string>icon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>$MIN</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict></plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
echo "Built $APP"
if [[ "${1:-}" == --install ]]; then
  rm -rf /Applications/BloodyReview.app
  cp -R "$APP" /Applications/
  echo "Installed /Applications/BloodyReview.app"
fi
