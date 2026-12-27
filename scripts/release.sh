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

OXBLOOD_SIGN_ID          which certificate, if you have several "Developer ID Application" ones
OXBLOOD_NOTARY_PROFILE   the saved notarization login (default: oxblood)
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
PROFILE=${OXBLOOD_NOTARY_PROFILE:-oxblood}
SIGN=(--force)

# Everything that can be wrong is checked before the slow part.
if $REHEARSE; then
  SIGN+=(--sign -)
else
  [[ -z $(git status --porcelain) ]] || die "commit your changes first, so the release matches a commit"
  ID=${OXBLOOD_SIGN_ID:-}
  if [[ -z $ID ]]; then
    IDS=$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ {print $2}')
    [[ -n $IDS ]] || die "no \"Developer ID Application\" certificate on this Mac. Make one in Xcode › Settings › Accounts › Manage Certificates, or try --rehearse"
    [[ $(wc -l <<<"$IDS") -eq 1 ]] || die "you have several Developer ID certificates. Put the one to use in OXBLOOD_SIGN_ID"
    ID=$IDS
  fi
  SIGN+=(--timestamp --sign "$ID")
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

say "Signing"
codesign "${SIGN[@]}" --options runtime "$APP"
codesign --verify --strict --verbose=2 "$APP"
ARCHS=$(lipo -archs "$APP/Contents/MacOS/Oxblood")
[[ $ARCHS == arm64 ]] || die "the app should be built for Apple silicon, not $ARCHS"

say "Making the DMG"
rm -f "$DMG" "$DMG.sha256"
! $REHEARSE || DMG=$OUT/Oxblood-$VERSION-rehearsal.dmg
TMP=$(mktemp -d)
DONE=false
finish() {
  hdiutil detach -quiet "$TMP/mount" 2>/dev/null || true
  rm -rf "$TMP/files"
  rmdir "$TMP/mount" "$TMP" 2>/dev/null || true
  # One that failed on the way shouldn't be shared by mistake.
  $DONE || rm -f "$DMG"
}
trap finish EXIT
mkdir "$TMP/files" "$TMP/mount"
ditto "$APP" "$TMP/files/Oxblood.app"
ln -s /Applications "$TMP/files/Applications"
hdiutil create -quiet -ov -volname Oxblood -fs HFS+ -format UDZO -srcfolder "$TMP/files" "$DMG"
codesign "${SIGN[@]}" "$DMG"

# What people will copy out of it has to be intact.
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$TMP/mount" "$DMG"
codesign --verify --strict "$TMP/mount/Oxblood.app" || die "the app inside the DMG has a broken signature"
hdiutil detach -quiet "$TMP/mount"

if $REHEARSE; then
  DONE=true
  say "Rehearsal done: $DMG. Don't share it: other Macs will block it."
  exit 0
fi

say "Notarizing (Apple usually takes a few minutes)"
# This covers the app inside too. notarytool can exit 0 for a refused DMG, so the status decides.
RESULT=$(xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait --output-format json) || die "notarizing failed: $RESULT"
if [[ $(plutil -extract status raw -o - - <<<"$RESULT") != Accepted ]]; then
  xcrun notarytool log "$(plutil -extract id raw -o - - <<<"$RESULT")" --keychain-profile "$PROFILE" >&2 || true
  die "Apple refused the DMG. The reasons are above"
fi
xcrun stapler staple "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
(cd "$OUT" && shasum -a 256 "${DMG##*/}" > "${DMG##*/}.sha256")
DONE=true
say "Ready to share: $DMG"

if $DRAFT; then
  say "Uploading a draft release"
  gh release create "$TAG" "$DMG" "$DMG.sha256" --repo "$REPO" --draft --target "$COMMIT" --title "Oxblood $VERSION" --generate-notes
  echo "Read it over and publish it there. That also creates the $TAG tag."
fi
