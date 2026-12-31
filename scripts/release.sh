#!/usr/bin/env bash
# Builds a copy of Oxblood that opens on any Apple silicon Mac: checked, signed, notarized and packed in a DMG.
# The version comes from package.blood. Raise it with: mise run bump patch
#
# Once per Mac, with a paid Apple Developer account:
# - Put the team's Developer ID Application certificate and its private key in the keychain, from a .p12.
# - Save a login for Apple's notary service: xcrun notarytool store-credentials notary-profile
# - For --draft: mise use -g packslip zstd, and Sealwax 0.4 or later, which hands over the update key once you approve.
# Installed copies only take updates signed with that key and by that team, so losing either means that people have to
# download the next version by hand.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'TEXT'
usage: scripts/release.sh [--draft | --sign | --rehearse]
  (nothing)    builds build/release/Oxblood-VERSION.dmg, signed and notarized
  --draft      also signs the update for people who have the app, and uploads both to a draft release on GitHub
  --sign       only the last part of --draft, for when the update key wasn't approved in time
  --rehearse   does everything but Apple's part and the upload; the DMG isn't for sharing

OXBLOOD_NOTARY_PROFILE   the saved notarization login (default: notary-profile)
OXBLOOD_KEY_REF          where the private update key is in the Sealwax vault of 1Password
TEXT
}
say() { printf '\n==> %s\n' "$*"; }
die() { printf 'release: %s\n' "$*" >&2; exit 1; }

DRAFT=false
SIGN=false
REHEARSE=false
[[ $# -le 1 ]] || { usage >&2; exit 2; }
case "${1:-}" in
  "") ;;
  --draft) DRAFT=true ;;
  --sign) SIGN=true ;;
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
KEY_REF=${OXBLOOD_KEY_REF:-op://Sealwax/Oxblood update key/password}
# Installed copies only take updates by the team they know.
TEAM=$(sed -n 's/^pub const UPDATE_TEAM: str = "\(.*\)"/\1/p' src/updates.blood)
PROJECT=$(sed -n 's/^pub const HOME_REPO: str = "\(.*\)"/\1/p' src/account.blood)
# The commit a finished and notarized app was built from. Without it, there's nothing to sign.
READY=$OUT/ready

# Sealwax asks on your iPhone and this Mac, and gives the key to that one script. It goes on standard input, since other
# programs can read a running one's environment.
sign_update() {
  local tool path=
  command -v sealwax >/dev/null || die "sealwax isn't installed, and it has the update key"
  # Sealwax runs it with only the system's own folders in PATH.
  for tool in gh packslip zstd; do
    command -v "$tool" >/dev/null || die "$tool isn't installed"
    path+=$(dirname "$(command -v "$tool")"):
  done
  say "Signing the update. Approve it in Sealwax, on your iPhone or this Mac, within an hour"
  sealwax run --stdin "$KEY_REF" --env "PATH=$path/usr/bin:/bin:/usr/sbin:/sbin" -- scripts/sign-update.sh ||
    die "the update isn't signed and uploaded. The app is ready, so to try only this part again: mise run release:sign"
  # Signing it twice would make a second draft.
  rm -f "$READY"
}
if $SIGN; then
  [[ -f $READY && -f $DMG ]] || die "there's no finished $VERSION to sign. Make it with: mise run release:draft"
  sign_update
  exit 0
fi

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
  [[ $REPO == "$PROJECT" ]] || die "this is $REPO, but the app looks for updates in $PROJECT"
  for tool in packslip zstd sealwax; do command -v "$tool" >/dev/null || die "$tool isn't installed. The top of scripts/release.sh says what a release needs"; done
  grep -qE "^## \[?$VERSION\]?( |$)" CHANGELOG.md 2>/dev/null || die "CHANGELOG.md has no notes for $VERSION. Draft them with: mise run notes"
  # Oxblood 0.2.0 and older close when they show notes with this in them, and an update shows the notes of every version since.
  ! grep -qF -e '<!--' CHANGELOG.md || die "CHANGELOG.md has the start of an HTML comment, which closes Oxblood 0.2.0 and older. Say it in words"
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
rm -f "$READY"
scripts/package.sh --out "$OUT"
if $DRAFT; then scripts/updater.sh --build >/dev/null; fi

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
  codesign --force --options runtime --sign - "$APP"
else
  codesign --force --options runtime --timestamp --sign "$ID" "$APP"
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

if $REHEARSE; then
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
DONE=true
say "Ready to share: $DMG"

if $DRAFT; then
  echo "$COMMIT" > "$READY"
  sign_update
fi
