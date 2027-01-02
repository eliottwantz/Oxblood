#!/usr/bin/env bash
# Signs the update that scripts/release.sh built, and uploads it with the DMG to a draft release on GitHub.
# The private update key never gets here: scripts/sealed/appcast.sh signs in Sealwax. Run this with: scripts/release.sh --sign
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -n ${SEALWAX_KEY:-} ]] || { echo "sign-update: run scripts/release.sh --sign" >&2; exit 1; }
OUT=build/release
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$OUT/Oxblood.app/Contents/Info.plist")
REPO=$(sed -n 's/^pub const HOME_REPO: str = "\(.*\)"/\1/p' src/account.blood)
DMG=$OUT/Oxblood-$VERSION.dmg
SPARKLE=$(scripts/sparkle.sh)
swiftc -O scripts/sealed/public-key.swift -o build/public-key
rm -rf "$OUT/update"
mkdir "$OUT/update"
scripts/appcast.sh "$OUT/Oxblood.app" "$DMG" > "$OUT/appcast-draft.xml"
xmllint --noout "$OUT/appcast-draft.xml"
sealwax run --stdin "$SEALWAX_KEY" --tool "$SPARKLE/bin/sign_update" --tool "$PWD/build/public-key" --file "$DMG" --file "$OUT/appcast-draft.xml" \
  --file assets/update-key.pub --result "$OUT/update/" -- scripts/sealed/appcast.sh "$DMG" "$OUT/appcast-draft.xml" assets/update-key.pub "$OUT/update"
xmllint --noout "$OUT/update/appcast.xml"
# Installed copies refuse a list or an update without a signature.
grep -q 'sparkle:edSignature="[^@"]' "$OUT/update/appcast.xml"
grep -q '^edSignature: ' "$OUT/update/appcast.xml"
gh release create "v$VERSION" "$DMG" "$OUT/update/appcast.xml" --repo "$REPO" --draft --target "$(<"$OUT/ready")" --title "$VERSION" --notes "$(scripts/notes.sh --print "$VERSION")"
echo "Publishing it also creates the v$VERSION tag."
