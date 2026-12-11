# Tasevka - Custom Iosevka Nerd Font

Tasevka is a fork of [custom-iosevka-nerd-font](https://github.com/awnion/custom-iosevka-nerd-font) by [awnion](https://github.com/awnion), the original author of this project's build tooling, release workflows, and AFIO font configuration. This fork builds on that work with the Tasevka name and custom glyph, weight, and italic settings.

> Showcase images are inherited from the original font and need regeneration for Tasevka.

<p align="right">More weight examples at the <a href="#examples">bottom of this page</a></p>

## Why Tasevka?

[Iosevka](https://typeof.net/Iosevka/) is one of the most customizable coding fonts out there: hundreds of glyph variants, adjustable spacing, weight, and width. **BUT** if you want Nerd Font icons (powerline symbols, devicons, file icons), you're stuck with the [prebuilt versions](https://github.com/ryanoasis/nerd-fonts) that ship a few default configurations. No custom glyphs, no weight tuning, no width control. Take it or leave it.

This repo is two things in one:

1. **Tasevka: a ready-to-use font.** Just grab it from [releases](https://github.com/tavlarides/custom-iosevka-nerd-font/releases) and install. Hand-picked glyph variants, carefully tuned weights, 9000+ Nerd Font icons, all done for you. Details: [Use Tasevka as-is](#use-Tasevka)

2. **A template for building your own custom Iosevka + Nerd Font.** Fork this repo, edit `private-build-plans.toml` to your taste, push 🚀 and GitHub Actions will build and release your font automatically. No local setup needed 🤷 Details: [Build your own](#build-your-own)

---

<a id="use-Tasevka"></a>

## Use Tasevka as-is

### Install (macOS)

```bash
brew tap tavlarides/tap
brew install --cask tavlarides/tap/font-tasevka
```

### Install (manual)

Grab the latest build from [releases](https://github.com/tavlarides/custom-iosevka-nerd-font/releases).

### What's inside (very opinionated)

- Custom glyph variants, including a single-storey `a` and `g`, curly diagonals, and a tall slashed `0`
- Font weights: 100 (thin), 200 (extra light), 300 (light), 400 (regular)
- Upright and italic styles (9.4°)
- Terminal spacing, sans serifs
- Optional character variants and stylistic sets enabled (`noCvSs = false`)
- Glyph names exported
- One width for both Tasevka and TasevkaThin (shape 600, with normal-width style metadata)

### TasevkaThin for editors without a weight selector

The release ZIP also includes **TasevkaThin**, a separate family with lighter shapes
mapped to the standard styles. Select `TasevkaThin` in Qt Creator or another editor:

| Editor style | Glyph shape |
|---|---|
| Regular | ExtraLight (200) |
| Bold | Light (300) |
| Italic | ExtraLight Italic (200) |
| Bold Italic | Light Italic (300) |

The style metadata uses standard Regular (400) and Bold (700) weights so editors
can select these styles normally. Glyph variants, terminal spacing, and ligatures
match Tasevka. Both families can be installed together.

Both families use the same width, with upright and italic styles. There is no
separate Extended family in the current build plan.

### vscode settings.json

```jsonc
...
"editor.fontFamily": "Tasevka",
"editor.fontLigatures": false,
"editor.fontWeight": "400",
"editor.fontSize": 16,
"editor.lineHeight": 21,
...
```

With a custom build using `noCvSs = false` (see below), select Iosevka OpenType variants in VS Code through `editor.fontLigatures`:

```jsonc
"editor.fontLigatures": "'ss05', 'cv42'",
```

These character variants and stylistic sets are separate from ligatures. If your build plan bakes a style set in with `variants.inherits`, enabling that same `ssNN` later will not visibly change the glyphs because it is already the default design.

---

<a id="build-your-own"></a>

## Build your own

### Option A: Fork + GitHub Actions (easiest)

1. Click **Fork** on GitHub.
2. Open the **Actions** tab in your fork and enable workflows if GitHub asks.
3. Open `private-build-plans.toml`, click the pencil icon, change the settings, and choose **Commit directly to the main branch**. You can also replace the file with a build plan from the [Iosevka customizer](https://typeof.net/Iosevka/customizer); keep the plan key `Tasevka`.
4. Wait for **Fork release** to finish, then open **Releases → Latest** in your fork and download `Tasevka-latest.zip`.

**Example:** To enable optional character variants and stylistic sets, change this one line in `private-build-plans.toml` (roughly 3× larger total TTF size):

```diff
-noCvSs = true
+noCvSs = false
```

Every successful build from a push to `main` in a fork creates a numbered release (e.g. `build-42.1`) marked **Latest**. This does not run in the original repository. You can also run or disable **Fork release** from the Actions tab.

After a successful **Fork release**, the **update-tap** job updates
`tavlarides/homebrew-tap` to that exact release, including every TTF from both
families. To enable it, add an Actions repository secret named
`HOMEBREW_TAP_TOKEN` in this font repository. Use a fine-grained personal access
token with access to `tavlarides/homebrew-tap` and **Contents: Read and write**.
The default `GITHUB_TOKEN` cannot push to a separate repository. Without the
secret, the job warns and skips the tap update; the font release still succeeds.
This automatic update only runs in `tavlarides/custom-iosevka-nerd-font`.

The token currently has a **90-day expiration**. Before it expires, renew or
replace it in [GitHub's fine-grained token settings](https://github.com/settings/personal-access-tokens)
and update the `HOMEBREW_TAP_TOKEN` value in this repository's
[Actions secrets](https://github.com/tavlarides/custom-iosevka-nerd-font/settings/secrets/actions).
An expired token causes the tap-update job to fail; the published font release
remains available.

To update the tap manually after any release, run
`PYTHON=python3 ./homebrew/update-tap.sh`.

### Option B: Local Docker build

```bash
FONT_NAMES="Tasevka TasevkaThin" VERDA_CACHE=.verda-cache ./build.sh
```

Fonts from both families will be in `_output`, bundled in one Tasevka ZIP. To build only
the lighter family, run `FONT_NAME=TasevkaThin ./build.sh`.

### Automatic upstream updates

The **Update upstream inputs** GitHub Action checks Iosevka and Nerd Fonts weekly and opens a PR with updated versions and patcher assets. See [setup and review instructions](nerd/README.md#automatic-upstream-updates).

---

## Links

- Iosevka webpage <https://typeof.net/Iosevka/>
- Build Iosevka font using docker <https://github.com/ejuarezg/containers/tree/master/iosevka_font#container-method>
- Nerd Font patcher <https://github.com/ryanoasis/nerd-fonts>

## License

This project is dual-licensed under either:

- MIT License ([LICENSE-MIT](LICENSE-MIT) or <http://opensource.org/licenses/MIT>)
- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <http://www.apache.org/licenses/LICENSE-2.0>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in this project by you, as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.

## TODO

- [ ] Windows friendly fontfamily name (might be already good, just need to test it)

## Examples

These inherited previews show the original upstream design. Regenerate them with the Tasevka fonts before using them as visual references.

### Dark theme showcase

#### 300

![Dark theme showcase](docs/imgs/generated/tasevka-showcase-dark-300.png)

#### 400

![Dark theme showcase](docs/imgs/generated/tasevka-showcase-dark-400.png)

#### 500

![Dark theme showcase](docs/imgs/generated/tasevka-showcase-dark-500.png)

#### 700

![Dark theme showcase](docs/imgs/generated/tasevka-showcase-dark-700.png)

### Light theme showcase

#### 300

![Light theme showcase](docs/imgs/generated/tasevka-showcase-light-300.png)

#### 400

![Light theme showcase](docs/imgs/generated/tasevka-showcase-light-400.png)

#### 500

![Light theme showcase](docs/imgs/generated/tasevka-showcase-light-500.png)

#### 700

![Light theme showcase](docs/imgs/generated/tasevka-showcase-light-700.png)
