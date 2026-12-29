#!/usr/bin/env bash
# Signs an app and what's inside it, the innermost first: scripts/sign.sh APP CODESIGN-OPTIONS...
set -euo pipefail
APP=${1:?which app?}
shift
INSIDE=$APP/Contents/Frameworks/Sparkle.framework
for part in "$INSIDE/Versions/B/Autoupdate" "$INSIDE/Versions/B/Updater.app" "$INSIDE" "$APP"; do
  codesign --force "$@" "$part"
done
codesign --verify --deep --strict "$APP"
