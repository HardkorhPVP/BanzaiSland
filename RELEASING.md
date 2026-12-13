# Releasing BanzaiSland

Stable releases publish only when a `vX.Y.Z` tag is pushed. Update both add-on TOC versions and the release notes to the same version, validate the addon on supported clients, commit the changes, and push the annotated tag.

The GitHub Action verifies the tag/version match, packages the `BanzaiSland` folder at the ZIP root using BigWigs Packager, creates a GitHub Release, and uploads the ZIP to CurseForge project `1793377`. Channels are GitHub and CurseForge (WowUp reads both); **Wago is retired** - the workflow passes no Wago token and the TOCs carry no `X-Wago-ID`. It ignores the existing `v1.0.0` release and earlier versions. Commits since the prior tag provide the generated release changelog. GPLv3, upstream attribution, font notices, and addon runtime assets remain in the packaged folder.

Required repository Actions secret: `CF_API_KEY`. GitHub Releases use the workflow's `GITHUB_TOKEN` with `contents: write`. A leftover `WAGO_API_TOKEN` secret is no longer read and can be deleted in the repository settings. See the repository Settings > Secrets and variables > Actions page; never put token values in source or logs.

## Checks and local build

- `node --test tests/` - TOC/interface/workflow checks, a compile check of every addon Lua file, and the offline Lua simulations (`tests/*.test.lua` in the client stand-in `tests/harness/`, LuaJIT required; the Lua tests are skipped without it) for Retail and Forever through both TOCs.
- `node tools/build-bundle.js` - builds from the committed addon folder: `dist/BanzaiSland-<version>.zip` (+ `.sha256`), the bundle-ready folder `dist/bundle/BanzaiSland/` and `dist/bundle/banzaisland-bundle-manifest.json` (file list with SHA-256, source commit, zip hash). It refuses to build while `addons/BanzaiSland` has uncommitted changes. `node tools/build-bundle.js --verify <folder> [manifest]` checks a vendored copy.
- Tests, tools and `dist/` are excluded from the automation package (`.pkgmeta`).

## 1.1.0 - included in BANZAI UI, last standalone release

Darren decided on 2026-12-12 that BanzaiSland becomes a folder bundled inside every BANZAI UI zip (ElvUI edition 1.6.0, EllesmereUI edition 1.2.0). The standalone CurseForge project `1793377` gets one final "now included in BANZAI UI" release - 1.1.0 - and is then retired. This repository's tree is the canonical BanzaiSland source; BANZAI UI jobs vendor `dist/bundle/BanzaiSland/` from a build of it, unchanged, and check it against the manifest.

1.1.0 is prepared on branch `release/1.1.0` and is **not published**: it ships together with the first BANZAI UI release that bundles it. Both TOCs declare version `1.1.0` and interfaces `120107, 120105, 16001` (Retail 12.1.7 / 12.1.5, Forever 1.60.1; order is immaterial) and `X-Website: https://hardkorhpvp.cloud`. The CurseForge project description for the retirement is `docs/store/curseforge-description-final.md` (Darren pastes it on CurseForge).

Before the tag: run the checks above, validate 1.1.0 in the real Forever and Retail clients (the notice window, `/bsl notice`, `/bsl status`, the new 120107 interface on Retail), and get Darren's word for publication. Keep the existing 1.0.0 and 1.0.1 releases and their assets unchanged.

## 1.0.1 Retail / Forever release

Both TOCs declared version `1.0.1` and interfaces `120105, 16001` (order is immaterial). Forever is in the Mainline family and selects `BanzaiSland_Mainline.toc` ahead of the unsuffixed fallback. Do not narrow the Mainline interface to Retail again; the dual-interface line has passed a real Forever 1.60.1 test.

The addon source already contains the final 1.0.0 font registry, seven approved display faces and their notices. BANZAI Default is Shojumaru at 105%; retired saved font choices migrate to that default. No development-build font files should be overlaid onto this source.

Before tagging, validate Retail and Forever simulations using the selected Mainline TOC, font selection/fallback and profile migration, materials, launcher, fresh install and upgrade. Audit the package against the addon source, including both TOCs and all font hashes/notices. Validate the complete candidate in the actual Forever client; the earlier TOC-only PASS does not replace this check. Keep the existing 1.0.0 release and its asset unchanged.

For 1.0.1, final live validation and publication approval were received on 2026-11-10 as `FOREVER BANZAISLAND PASS`. The validated runtime commit is `2b971fb`; release-finalization documentation must not change its addon files. Never read or expose secret values.
