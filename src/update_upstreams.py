#!/usr/bin/env python3
"""Update pinned upstream releases and their maintenance documentation."""

import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def version(value):
    if not re.fullmatch(r"\d+\.\d+\.\d+", value):
        raise ValueError(f"Expected a stable major.minor.patch version, got {value!r}")
    return tuple(map(int, value.split('.')))


def latest_release(repository):
    result = subprocess.run(
        ['gh', 'api', f'repos/{repository}/releases/latest'],
        check=True, capture_output=True, text=True,
    )
    release = json.loads(result.stdout)
    if release.get('draft') or release.get('prerelease'):
        raise ValueError(f'{repository}: expected a published stable release')
    tag = release['tag_name']
    if not tag.startswith('v'):
        raise ValueError(f'{repository}: unexpected release tag {tag!r}')
    version(tag[1:])
    return tag[1:], release


def update(root=ROOT):
    dockerfile = root / 'Dockerfile'
    docker = dockerfile.read_text()
    match = re.search(r'^ARG IOSEVKA_VERSION=(\S+)$', docker, re.MULTILINE)
    if not match:
        raise ValueError('Missing IOSEVKA_VERSION in Dockerfile')
    old_iosevka = match[1]
    old_nerd = (root / 'nerd/VERSION').read_text().strip()
    # Resolve and validate both releases before changing any files.
    iosevka, _ = latest_release('be5invis/Iosevka')
    nerd, release = latest_release('ryanoasis/nerd-fonts')
    iosevka = iosevka if version(iosevka) > version(old_iosevka) else old_iosevka
    nerd = nerd if version(nerd) > version(old_nerd) else old_nerd
    if (iosevka, nerd) == (old_iosevka, old_nerd):
        print('Upstream inputs are already up to date.')
        return False

    guide = root / 'nerd/README.md'
    docs, count = re.subn(
        r'^Pinned upstream inputs:.*$',
        f'Pinned upstream inputs: Nerd Fonts **{nerd}**, Iosevka **{iosevka}**. '
        'Bun is pinned separately in the root `Dockerfile`.',
        guide.read_text(), flags=re.MULTILINE,
    )
    if count != 1:
        raise ValueError('Expected one pinned upstream inputs line in nerd/README.md')

    if nerd != old_nerd:
        assets = [a for a in release['assets'] if a['name'] == 'FontPatcher.zip']
        if len(assets) != 1:
            raise ValueError('Nerd Fonts release must contain one FontPatcher.zip')
        subprocess.run(['bash', str(root / 'nerd/download_glyphs.sh'), nerd], check=True)
        print(f'Nerd Fonts: {old_nerd} -> {nerd}')
    if iosevka != old_iosevka:
        dockerfile.write_text(docker[:match.start(1)] + iosevka + docker[match.end(1):])
        print(f'Iosevka: {old_iosevka} -> {iosevka}')
    guide.write_text(docs)
    return True


if __name__ == '__main__':
    update()
