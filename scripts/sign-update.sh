#!/usr/bin/env bash
# Signs the update that scripts/release.sh built, and uploads it with the DMG to a draft release on GitHub.
# The private update key comes on standard input, from Sealwax. Run it with: scripts/release.sh --sign
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ! -t 0 ]] || { echo "Run this through sealwax: scripts/release.sh --sign" >&2; exit 1; }
# Kept aside for the one command below that needs it, so nothing else here reads it by mistake.
exec 3<&0 </dev/null
OUT=build/release
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$OUT/Oxblood.app/Contents/Info.plist")
REPO=$(sed -n 's/^pub const HOME_REPO: str = "\(.*\)"/\1/p' src/account.blood)
TEAM=$(sed -n 's/^pub const UPDATE_TEAM: str = "\(.*\)"/\1/p' src/updates.blood)
RELEASE=$(scripts/updater.sh)/build/release
rm -rf "$OUT/update"
# The log is public and for good, so a signature that isn't yours can be noticed. The update is made from the
# finished app, with patches from the last versions, and the DMG is for people who don't have the app yet.
"$RELEASE" make --app "$OUT/Oxblood.app" --project "github.com/$REPO" --public-key assets/update-key.pub \
  --key-command 'cat <&3' --team "$TEAM" --out "$OUT/update" --also "$OUT/Oxblood-$VERSION.dmg" \
  --draft "$(<"$OUT/ready")"
echo "Publishing it also creates the v$VERSION tag."
