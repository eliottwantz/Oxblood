#!/usr/bin/env bash
# Writes the feed that tells copies of Oxblood about a version: scripts/appcast.sh DMG APP URL > appcast.xml
# What follows URL goes to Sparkle's sign_update, to say which key to sign with.
set -euo pipefail
cd "$(dirname "$0")/.."
DMG=${1:?which dmg?} APP=${2:?which app?} URL=${3:?where will the dmg be?}
shift 3
[[ $# -gt 0 ]] || set -- --account com.develiott.Oxblood
info() { plutil -extract "$1" raw -o - "$APP/Contents/Info.plist"; }
VERSION=$(info CFBundleShortVersionString)
# The signature and the length, as attributes.
SIGNED=$("$(scripts/sparkle.sh)/bin/sign_update" "$@" "$DMG")
[[ $SIGNED =~ ^sparkle:edSignature=\"[A-Za-z0-9+/=]+\"\ length=\"[0-9]+\"$ ]] || { echo "appcast: couldn't sign the update: $SIGNED" >&2; exit 1; }
cat <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Oxblood</title>
    <item>
      <title>Oxblood $VERSION</title>
      <pubDate>$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')</pubDate>
      <link>https://github.com/eliottwantz/Oxblood/releases/tag/v$VERSION</link>
      <sparkle:version>$(info CFBundleVersion)</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$(info LSMinimumSystemVersion)</sparkle:minimumSystemVersion>
      <enclosure url="$URL" type="application/octet-stream" $SIGNED />
    </item>
  </channel>
</rss>
XML
