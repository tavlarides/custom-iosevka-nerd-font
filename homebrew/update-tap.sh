#!/usr/bin/env bash
set -euo pipefail

REPO="tavlarides/custom-iosevka-nerd-font"
TAP_REPO="tavlarides/homebrew-tap"
FONT_NAME="Tasevka"
PYTHON=${PYTHON:-python}
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Fork builds use build-N.M tags; an explicit tag can also select a versioned release.
TAG=${1:-$(gh release view -R "$REPO" --json tagName -q .tagName)}
VERSION=${TAG#v}

echo "Updating tap for ${FONT_NAME} ${VERSION}..."

TAP_WORK_DIR=$(mktemp -d)
trap 'rm -rf "$TAP_WORK_DIR"' EXIT

gh release download "$TAG" \
  -R "$REPO" \
  --pattern "${FONT_NAME}-*.zip" \
  --dir "$TAP_WORK_DIR"

# Generate the checksum and font entries from the actual archive, including all widths/slopes.
"$PYTHON" - "$SCRIPT_DIR" "$TAP_WORK_DIR" "$TAG" "$VERSION" <<'PY'
import hashlib
from pathlib import Path, PurePosixPath
import sys
from zipfile import ZipFile

script_dir, work_dir = map(Path, sys.argv[1:3])
tag, version = sys.argv[3:5]
archives = list(work_dir.glob('Tasevka-*.zip'))
if len(archives) != 1:
    raise SystemExit('Expected exactly one Tasevka release archive')
archive = archives[0]
with ZipFile(archive) as zipped:
    fonts = sorted(name for name in zipped.namelist() if name.lower().endswith('.ttf'))
if not fonts:
    raise SystemExit('Release archive contains no TTF files')
for name in fonts:
    p = PurePosixPath(name)
    if p.is_absolute() or '..' in p.parts or any(c in name for c in '\\"\n\r#'):
        raise SystemExit(f'Unsupported font path: {name!r}')
text = (script_dir / 'font-tasevka.template.rb').read_text()
for key, value in {
    'VERSION': version,
    'SHA256': hashlib.sha256(archive.read_bytes()).hexdigest(),
    'TAG': tag,
    'ASSET': archive.name,
    'FONTS': '\n'.join(f'  font "{name}"' for name in fonts),
}.items():
    text = text.replace(f'@@{key}@@', value)
(work_dir / 'font-tasevka.rb').write_text(text)
PY

gh repo clone "$TAP_REPO" "$TAP_WORK_DIR/homebrew-tap"
mkdir -p "$TAP_WORK_DIR/homebrew-tap/Casks"
cp "$TAP_WORK_DIR/font-tasevka.rb" "$TAP_WORK_DIR/homebrew-tap/Casks/font-tasevka.rb"

cd "$TAP_WORK_DIR/homebrew-tap"
git add Casks/font-tasevka.rb
if git diff --cached --quiet; then
  echo "Tap is already up to date"
  exit 0
fi
git commit -m "${FONT_NAME} ${VERSION}"
git push origin HEAD

echo "Done: ${FONT_NAME} ${VERSION} pushed to ${TAP_REPO}"
