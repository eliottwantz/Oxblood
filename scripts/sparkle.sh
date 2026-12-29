#!/usr/bin/env bash
# Downloads Sparkle, which installs updates, the first time it's needed. Prints the folder it's in.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=2.11.1
SHA256=d1ab0b72bb04127d1bc3c530a65521a69399149c772d18937e4b5a18a73ade98
DIR=$PWD/build/sparkle-$VERSION
if [[ ! -d $DIR ]]; then
  mkdir -p build
  TMP=$(mktemp -d build/sparkle.XXXXXX)
  trap 'rm -rf "$TMP"' EXIT
  curl -fsSL --retry 3 -o "$TMP/sparkle.tar.xz" "https://github.com/sparkle-project/Sparkle/releases/download/$VERSION/Sparkle-$VERSION.tar.xz"
  shasum -a 256 -c - >/dev/null <<<"$SHA256  $TMP/sparkle.tar.xz" || { echo "sparkle: the download isn't the Sparkle $VERSION we know" >&2; exit 1; }
  mkdir "$TMP/files"
  tar -xJf "$TMP/sparkle.tar.xz" -C "$TMP/files"
  mv "$TMP/files" "$DIR"
fi
echo "$DIR"
