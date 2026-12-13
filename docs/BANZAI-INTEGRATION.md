# BanzaiSland and BANZAI UI

**BanzaiSland is now included in BANZAI UI** (ElvUI 1.6.0 and EllesmereUI 1.2.0): every BANZAI UI download carries the `BanzaiSland` folder. BanzaiSland still runs on its own without BANZAI UI. With BANZAI UI, the two are designed to sit together at the top centre of the screen as one identity.

## Included in BANZAI UI (1.1.0)

- **One folder.** BANZAI UI ships the unchanged `BanzaiSland` addon folder next to its own folders. The standalone download uses the same folder name, so WowUp / CurseForge keep one copy (whichever was installed or updated last). See [INSTALLATION.md](INSTALLATION.md#banzaisland-inside-banzai-ui).
- **One-time notice.** Once per account, out of combat, a dismissible window says: "BanzaiSland is now included in BANZAI UI. If you use BANZAI UI, you can remove the standalone BanzaiSland from WowUp/CurseForge - your settings are kept." The dismissal is remembered in `BanzaiSlandDB.bundleNotice`; `/bsl notice` shows it again.
- **Version guard.** A second BanzaiSland loaded in the same session (another folder name) stays off and says so in one chat line; the running copy publishes `BanzaiSlandLoaded = { addon, version }`. An older copy that replaced a newer one says so once at login (`BanzaiSlandDB.lastVersion`).
- **Saved variables unchanged:** `BanzaiSlandDB`, `BanzaiSlandCharDB`.

### For the BANZAI UI editions

| Read | Gives |
|---|---|
| `BanzaiSlandAPI.addonVersion` | BanzaiSland's own version string, for example `"1.1.0"` (1.1.0 and later; `nil` on 1.0.x) |
| `BanzaiSlandAPI.GetAddonVersion()` | the same, as a function |
| `BanzaiSlandAPI.IsAddonVersionAtLeast("1.1.0")` | `true` when the running BanzaiSland is that version or newer (numeric compare; `-RC1`/`-dev` count as older) |
| `BanzaiSlandAPI.capabilities.addonVersion` | `true` when the three above exist |
| `BanzaiSlandAPI.version` | still the **extension API version, 1** - not the addon version. Extensions check `API.version ~= 1`, so it stays a number. |
| `BanzaiSlandAPI.HostsBanzaiLauncher()` | unchanged launcher-host contract (below) |

Vendor the folder from `dist/bundle/BanzaiSland/` of a local build (`node tools/build-bundle.js`) and check it against `dist/bundle/banzaisland-bundle-manifest.json` (every file with its SHA-256 and the source commit). Do not edit files inside the vendored folder; change BanzaiSland in its own repository and vendor again.

## The BANZAI SLAND launcher

The island's top edge carries the **BANZAI SLAND** mark - the BANZAI bamboo wordmark and *SLAND* in the display font you chose (BanzaiSland's own choice; BANZAI UI's font setting is separate). It is one mark with two halves you can click:

- **BANZAI** → opens **BANZAI UI's settings** (on its Home page). Not in combat; a short line in chat says so.
- **SLAND** → opens **BanzaiSland's settings**.

Point at either half for a tooltip. The BANZAI half glows faintly on hover; SLAND brightens.

### Without BANZAI UI

The mark is still there - it is BanzaiSland's identity. Clicking BANZAI says once, in chat, that BANZAI UI is not installed. Nothing else changes.

## One launcher, not two

BANZAI UI has its own small BANZAI wordmark at the top centre, which opens its settings. From **BANZAI UI 1.3.8** the two addons agree on who presents it:

- While BanzaiSland is showing the integrated BANZAI SLAND mark, **BANZAI UI's standalone wordmark steps aside**. You see one launcher.
- When BanzaiSland does not have room for the mark - a very small idle island style such as *Dot* or *Percent* - **BANZAI UI may resume its standalone wordmark** until the mark returns.
- When BanzaiSland is **disabled**, blocked by the original-Island conflict, or not installed, BANZAI UI behaves exactly as before: its own **BANZAI logo** setting (BANZAI › Appearance › Branding) decides.

Your **BANZAI logo** setting in BANZAI UI is never changed by BanzaiSland. Turn it off and it stays off; leave it on and the wordmark simply waits while BanzaiSland hosts the launcher.

The hand-over happens instantly, in either load order, with no polling - and nothing of BANZAI UI's frames or saved settings is touched by BanzaiSland.

## Requirements

| | |
|---|---|
| BanzaiSland | 1.0.0 or newer (the hand-over has been part of BanzaiSland since 0.2.1); 1.1.0 is the copy included in BANZAI UI |
| BANZAI UI | **1.3.8** or newer - BANZAI UI 1.4.0 is the matching release (older BANZAI UI still works: both launchers show, and you can turn its wordmark off in BANZAI › Appearance › BANZAI logo yourself) |

## Looks

The BANZAI half keeps BANZAI UI's own bamboo wordmark colours; SLAND is violet on Glass and Solid and a deep plum ink on Hardkorh Parchment. The mark does not move or scale on hover and does not change with the accent.

## Screenshots

| File | Shows |
|---|---|
| `images/13_banzai_sland_launcher.png` | the mark on the island's top edge, close crop |
| `images/19_banzai_integration.png` | BanzaiSland and BANZAI UI together, one launcher |
| `images/20_full_ecosystem.png` | the full BANZAI screen |
