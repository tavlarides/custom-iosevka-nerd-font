# Updating Tasevka and its upstream inputs

Pinned upstream inputs: Nerd Fonts **3.5.1**, Iosevka **34.10.0**. Bun is pinned separately in the root `Dockerfile`.

1. Check releases of [Iosevka](https://github.com/be5invis/Iosevka/releases), [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts/releases), and [Bun](https://github.com/oven-sh/bun/releases). Update Iosevka and Bun versions in the root `Dockerfile`; keep the custom design in `private-build-plans.toml`.
2. From the repository root, run `./nerd/download_glyphs.sh` (uses `nerd/VERSION`; pass an explicit version to update the pin). This imports the official `FontPatcher.zip`: patcher, Python helpers, glyph names, and icon sets together. Keep upstream code unchanged; project-specific behavior belongs in `src/nerd-patcher.py`. This maintenance guide stays in `nerd/README.md`; the refresh replaces `nerd/glyphs/README.md` with the upstream documentation.
3. Build the local image with `docker buildx build --load -t tasevka-builder:local .`, then run `IMAGE_REF=tasevka-builder:local VERDA_CACHE=.verda-cache ./build.sh`. Check OpenType features with `python3 src/check_opentype_features.py --build-plan private-build-plans.toml _output/*.ttf` and generate previews with `python3 src/generate_showcase_matrix.py --font-dir _output`. Review visual changes before accepting new reference PNGs.
4. Keep bulk glyph/mapping updates in a separate commit from reviewable code and CI changes. Keep the pinned versions above in sync. See [release instructions](../docs/RELEASING.md) for publishing.

The [icon-set inventory](glyphs/README.md) is supplied by Nerd Fonts; its individual versions follow that release, not necessarily each icon project's newest release.

## Automatic upstream updates

The **Update upstream inputs** workflow checks stable Iosevka and Nerd Fonts releases
on Mondays at 07:23 UTC and can also be run from the Actions tab. It opens or updates
one PR on `automation/update-upstreams` when newer versions are available, without
merging it. It never downgrades a pin or selects a prerelease.

Iosevka updates change `IOSEVKA_VERSION` in the Dockerfile. Nerd Fonts updates import
the official `FontPatcher.zip`, replacing the patcher, helpers, glyph names, and glyph
assets together, and update `nerd/VERSION`. This guide follows both pins; the download
script reads the Nerd Fonts pin instead of duplicating a version number.
The font design, project release version, and Bun version are maintained separately.

After committing these files to the default branch, enable scheduled workflows in
this fork and enable **Settings → Actions → General → Workflow permissions → Allow
GitHub Actions to create and approve pull requests**. With the default `GITHUB_TOKEN`,
GitHub may require **Approve workflows to run** on the generated PR before the PR
build and visual checks start. For checks without this approval, optionally configure
an `UPSTREAM_UPDATE_TOKEN` secret with a fine-grained personal access token granting
this repository Contents and Pull requests read/write permissions.

Review upstream compatibility and visual differences before merging. Existing
reference images still need regeneration for Tasevka; the updater does not automatically
accept new visual baselines. Once merged into main, the fork release workflow builds
and publishes the updated font.

GitHub documentation: [workflow token behavior](https://docs.github.com/en/actions/concepts/security/github_token)
and [workflow permissions](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/managing-github-actions-settings-for-a-repository).
