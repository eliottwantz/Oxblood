#!/usr/bin/env bash
# Builds a copy of Oxblood that opens on any Apple silicon Mac: checked, signed, notarized and packed in a DMG.
# The version comes from package.blood. See "Release it" in README.md for the one-time setup.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'TEXT'
usage: scripts/release.sh [--draft | --rehearse]
  (nothing)    builds build/release/Oxblood-VERSION.dmg, signed and notarized
  --draft      also uploads it to a draft release on GitHub, for you to publish
  --rehearse   does everything but Apple's part and the upload; the DMG isn't for sharing

OXBLOOD_TEAM_ID          the Apple Developer team that signs it (default: TU3N92HFXF)
OXBLOOD_NOTARY_PROFILE   the saved notarization login (default: notary-profile)
TEXT
}
PLIST='<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">'
say() { printf '\n==> %s\n' "$*"; }
die() { printf 'release: %s\n' "$*" >&2; exit 1; }

DRAFT=false
REHEARSE=false
[[ $# -le 1 ]] || { usage >&2; exit 2; }
case "${1:-}" in
  "") ;;
  --draft) DRAFT=true ;;
  --rehearse) REHEARSE=true ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "the version in package.blood should look like 1.2.3, not '$VERSION'"
TAG=v$VERSION
OUT=build/release
APP=$OUT/Oxblood.app
DMG=$OUT/Oxblood-$VERSION.dmg
PROFILE=${OXBLOOD_NOTARY_PROFILE:-notary-profile}
TEAM=${OXBLOOD_TEAM_ID:-TU3N92HFXF}

# Everything that can be wrong is checked before the slow part.
if ! $REHEARSE; then
  [[ -z $(git status --porcelain) ]] || die "commit your changes first, so the release matches a commit"
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null ||
    die "can't sign in to Apple's notary service. To save a login: xcrun notarytool store-credentials $PROFILE"
fi
if $DRAFT; then
  COMMIT=$(git rev-parse HEAD)
  REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner) || die "gh can't find this repository on GitHub"
  gh api "repos/$REPO/commits/$COMMIT" --silent 2>/dev/null || die "push commit ${COMMIT:0:12} to $REPO first"
  # Lists drafts too, which looking a release up by its tag wouldn't find.
  TAGS=$(gh api --paginate "repos/$REPO/releases" --jq '.[].tag_name') || die "can't read the releases of $REPO"
  ! grep -qxF "$TAG" <<<"$TAGS" || die "$REPO already has a $TAG release. Raise the version in package.blood"
fi

say "Checking"
blood check
blood test
blood lint

say "Building $VERSION"
scripts/package.sh --out "$OUT"

TMP=$(mktemp -d)
DONE=false
finish() {
  hdiutil detach -quiet "$TMP/mount" 2>/dev/null || true
  # A disk image that's still mounted there must not be deleted from.
  rmdir "$TMP/mount" 2>/dev/null || true
  [[ -e $TMP/mount ]] || rm -rf "$TMP"
  # One that failed on the way shouldn't be shared by mistake.
  $DONE || rm -f "$DMG"
}
trap finish EXIT

# Apple keeps the Developer ID key and signs with it, so codesign can't. Only Xcode can ask for that, when it
# exports an archive. This one is made by hand, around the app.
sign_app() {
  local archive=$TMP/Oxblood.xcarchive id
  id=$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")
  mkdir -p "$archive/Products/Applications"
  ditto "$APP" "$archive/Products/Applications/Oxblood.app"
  cat > "$archive/Info.plist" <<XML
$PLIST<dict>
  <key>ArchiveVersion</key><integer>2</integer>
  <key>Name</key><string>Oxblood</string>
  <key>SchemeName</key><string>Oxblood</string>
  <key>CreationDate</key><date>$(date -u +%Y-%m-%dT%H:%M:%SZ)</date>
  <key>ApplicationProperties</key><dict>
    <key>ApplicationPath</key><string>Applications/Oxblood.app</string>
    <key>Architectures</key><array><string>arm64</string></array>
    <key>CFBundleIdentifier</key><string>$id</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>Team</key><string>$TEAM</string>
  </dict>
</dict></plist>
XML
  cat > "$TMP/export.plist" <<XML
$PLIST<dict>
  <key>method</key><string>developer-id</string>
  <key>destination</key><string>export</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM</string>
</dict></plist>
XML
  xcodebuild -exportArchive -quiet -archivePath "$archive" -exportPath "$TMP/export" -exportOptionsPlist "$TMP/export.plist" ||
    die "Xcode couldn't sign the app. Check that it's signed in to team $TEAM, and that the team's Developer ID Application certificate hasn't expired"
  rm -rf "$APP"
  ditto "$TMP/export/Oxblood.app" "$APP"
  codesign --verify --strict -R "=anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists \
    and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = $TEAM" "$APP" ||
    die "the app isn't signed with the team's Developer ID"
}

# notarytool can exit 0 for something refused, so the status decides.
notarize() {
  local result
  result=$(xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait --output-format json) || die "notarizing failed: $result"
  if [[ $(plutil -extract status raw -o - - <<<"$result") != Accepted ]]; then
    xcrun notarytool log "$(plutil -extract id raw -o - - <<<"$result")" --keychain-profile "$PROFILE" >&2 || true
    die "Apple refused ${1##*/}. The reasons are above"
  fi
}

say "Signing"
rm -f "$DMG" "$DMG.sha256"
# Apple only notarizes apps with the hardened runtime. Xcode's export keeps it, but doesn't add it.
codesign --force --options runtime --sign - "$APP"
if $REHEARSE; then DMG=$OUT/Oxblood-$VERSION-rehearsal.dmg; else sign_app; fi
codesign --verify --strict --verbose=2 "$APP"
SIGNED=$(codesign -dv "$APP" 2>&1)
[[ $SIGNED =~ flags=[^[:space:]]*runtime ]] || die "the app is signed without the hardened runtime"
ARCHS=$(lipo -archs "$APP/Contents/MacOS/Oxblood")
[[ $ARCHS == arm64 ]] || die "the app should be built for Apple silicon, not $ARCHS"

if ! $REHEARSE; then
  say "Notarizing the app (Apple usually takes a few minutes)"
  ditto -c -k --keepParent "$APP" "$TMP/Oxblood.zip"
  notarize "$TMP/Oxblood.zip"
  # With Apple's answer inside, the app opens offline too, wherever it's copied.
  xcrun stapler staple "$APP"
  spctl --assess --type execute --verbose=2 "$APP"
fi

say "Making the DMG"
mkdir "$TMP/files" "$TMP/mount"
ditto "$APP" "$TMP/files/Oxblood.app"
ln -s /Applications "$TMP/files/Applications"
hdiutil create -quiet -ov -volname Oxblood -fs HFS+ -format UDZO -srcfolder "$TMP/files" "$DMG"

# What people will copy out of it has to be intact.
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$TMP/mount" "$DMG"
codesign --verify --strict "$TMP/mount/Oxblood.app" || die "the app inside the DMG has a broken signature"
hdiutil detach -quiet "$TMP/mount"

if $REHEARSE; then
  DONE=true
  say "Rehearsal done: $DMG. Don't share it: other Macs will block it."
  exit 0
fi

say "Notarizing the DMG"
notarize "$DMG"
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"
(cd "$OUT" && shasum -a 256 "${DMG##*/}" > "${DMG##*/}.sha256")
DONE=true
say "Ready to share: $DMG"

if $DRAFT; then
  say "Uploading a draft release"
  gh release create "$TAG" "$DMG" "$DMG.sha256" --repo "$REPO" --draft --target "$COMMIT" --title "Oxblood $VERSION" --generate-notes
  echo "Read it over and publish it there. That also creates the $TAG tag."
fi
