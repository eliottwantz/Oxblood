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
  ID=$(security find-identity -v -p codesigning | awk -v team="($TEAM)" '/"Developer ID Application:/ && index($0, team) && !id {id = $2} END {print id}')
  [[ -n $ID ]] || die "no Developer ID Application certificate for team $TEAM in the keychain. Import its .p12, or try --rehearse"
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null ||
    die "can't sign in to Apple's notary service. To save a login: xcrun notarytool store-credentials $PROFILE"
fi
if $DRAFT; then
  COMMIT=$(git rev-parse HEAD)
  REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner) || die "gh can't find this repository on GitHub"
  [[ -s assets/sparkle-public-key.txt ]] || die "there's no key to sign updates with yet, so nobody could install the next version from the app. Run: mise run release:key"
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
# Apple only notarizes apps with the hardened runtime.
if $REHEARSE; then
  DMG=$OUT/Oxblood-$VERSION-rehearsal.dmg
  scripts/sign.sh "$APP" --options runtime --sign -
else
  scripts/sign.sh "$APP" --options runtime --timestamp --sign "$ID"
fi
if ! $REHEARSE; then
  codesign --verify --strict -R "=anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists \
      and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = $TEAM" "$APP" ||
    die "the app isn't signed with the team's Developer ID"
fi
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
# On macOS 27, every other HFS+ image comes out corrupt, and hdiutil calls it a success.
hdiutil create -quiet -ov -volname Oxblood -fs APFS -format UDZO -srcfolder "$TMP/files" "$DMG"
hdiutil verify -quiet "$DMG" || die "macOS made a corrupt DMG. Try again"
if ! $REHEARSE; then codesign --timestamp --sign "$ID" "$DMG"; fi

# What people will copy out of it has to be intact.
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$TMP/mount" "$DMG"
codesign --verify --strict "$TMP/mount/Oxblood.app" || die "the app inside the DMG has a broken signature"
hdiutil detach -quiet "$TMP/mount"

# The feed has the DMG's signature, so it's made last. Stapling changes the DMG.
feed() {
  [[ -s assets/sparkle-public-key.txt ]] || { echo "No assets/sparkle-public-key.txt, so no appcast.xml"; return; }
  [[ $("$(scripts/sparkle.sh)/bin/generate_keys" --account com.develiott.Oxblood -p) == "$(tr -d '[:space:]' < assets/sparkle-public-key.txt)" ]] ||
    die "the key in your keychain isn't the one the app trusts. See scripts/release-key.sh"
  scripts/appcast.sh "$DMG" "$APP" "https://github.com/eliottwantz/Oxblood/releases/download/$TAG/${DMG##*/}" > "$TMP/appcast.xml"
  local sum
  sum=$(sed -n 's/.*sparkle:edSignature="\([^"]*\)".*/\1/p' "$TMP/appcast.xml")
  "$(scripts/sparkle.sh)/bin/sign_update" --account com.develiott.Oxblood --verify "$DMG" "$sum" || die "the update's signature is wrong"
  xmllint --noout "$TMP/appcast.xml"
  mv "$TMP/appcast.xml" "$OUT/appcast.xml"
}
rm -f "$OUT/appcast.xml"

if $REHEARSE; then
  feed
  DONE=true
  say "Rehearsal done: $DMG. Don't share it: other Macs will block it."
  exit 0
fi

say "Notarizing the DMG"
notarize "$DMG"
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
(cd "$OUT" && shasum -a 256 "${DMG##*/}" > "${DMG##*/}.sha256")
feed
DONE=true
say "Ready to share: $DMG"

if $DRAFT; then
  say "Uploading a draft release"
  # Copies of the app look for appcast.xml in the latest release.
  gh release create "$TAG" "$DMG" "$DMG.sha256" "$OUT/appcast.xml" --repo "$REPO" --draft --target "$COMMIT" --title "Oxblood $VERSION" --generate-notes
  echo "Read it over and publish it there. That also creates the $TAG tag."
fi
