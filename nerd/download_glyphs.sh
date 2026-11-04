#!/usr/bin/env bash
# Download the official FontPatcher.zip from a tagged Nerd Fonts release.
# Update font-patcher, Python helpers, glyphnames.json and glyph assets together.
# Usage: /path/to/nerd/download_glyphs.sh [version] (default: nerd/VERSION).
# Run from any working directory; files are installed beside this script.
# Leave the local maintenance guide in nerd/README.md untouched.
# Extract in a temporary directory, remove it on exit, and leave changes uncommitted.
set -euo pipefail

DEST=$(cd "$(dirname "$0")" && pwd)
VERSION=${1:-$(tr -d '[:space:]' < "$DEST/VERSION")}
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Expected a stable major.minor.patch version" >&2
    exit 1
fi
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT

curl -fSL --retry 3 \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/v${VERSION}/FontPatcher.zip" \
    -o "$TEMP/FontPatcher.zip"
unzip -q "$TEMP/FontPatcher.zip" -d "$TEMP/upstream"
# Validate the bundle before replacing the vendored files.
test -f "$TEMP/upstream/font-patcher"
test -f "$TEMP/upstream/glyphnames.json"
test -d "$TEMP/upstream/bin"
test -d "$TEMP/upstream/src/glyphs"
cp "$TEMP/upstream/font-patcher" "$DEST/font-patcher"
cp "$TEMP/upstream/glyphnames.json" "$DEST/glyphnames.json"
# Remove files dropped by upstream instead of carrying stale helpers or icons forward.
rm -rf "$DEST/bin" "$DEST/glyphs"
mkdir -p "$DEST/bin" "$DEST/glyphs"
cp -R "$TEMP/upstream/bin/." "$DEST/bin/"
cp -R "$TEMP/upstream/src/glyphs/." "$DEST/glyphs/"
printf '%s\n' "$VERSION" > "$DEST/VERSION"
