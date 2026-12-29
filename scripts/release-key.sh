#!/usr/bin/env bash
# Makes the key that updates are signed with, once. The private half stays in your login keychain, and
# the public half goes in assets/sparkle-public-key.txt, to commit. Every copy of Oxblood you release
# only installs updates signed with it, so back it up: losing it means that people have to download
# the next version by hand.
set -euo pipefail
cd "$(dirname "$0")/.."
ACCOUNT=com.develiott.Oxblood
FILE=assets/sparkle-public-key.txt
TOOL=$(scripts/sparkle.sh)/bin/generate_keys
if ! KEY=$("$TOOL" --account "$ACCOUNT" -p 2>/dev/null); then
  [[ ! -s $FILE ]] || { echo "release-key: $FILE is there but its private half isn't in this keychain. Import your backup: $TOOL --account $ACCOUNT -f BACKUP" >&2; exit 1; }
  "$TOOL" --account "$ACCOUNT" >/dev/null
  KEY=$("$TOOL" --account "$ACCOUNT" -p)
fi
[[ $KEY =~ ^[A-Za-z0-9+/]{43}=$ ]] || { echo "release-key: that doesn't look like a public key: $KEY" >&2; exit 1; }
[[ ! -s $FILE || $(tr -d '[:space:]' < "$FILE") == "$KEY" ]] || { echo "release-key: $FILE has another key than your keychain. Copies already released only trust that one" >&2; exit 1; }
echo "$KEY" > "$FILE"
cat <<TEXT
The public key is in $FILE: commit it.
Back up the private one now. Save it to a file, put that in your password manager, then delete the file:
  $TOOL --account $ACCOUNT -x oxblood-update-key.txt
TEXT
