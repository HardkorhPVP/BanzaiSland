# Installing BanzaiSland

BanzaiSland 1.1.0 supports **Retail 12.1.7 / 12.1.5** (Interface 120107, 120105) and **Forever 1.60.1** (Interface 16001). **BanzaiSland is now included in BANZAI UI** (ElvUI 1.6.0 and EllesmereUI 1.2.0): with BANZAI UI you already have it.

> **One rule before anything else:** BanzaiSland and the original **Island** addon must not run at the same time. BanzaiSland is built from Island and does the same job. If both are enabled, BanzaiSland prints one line in chat at login and stays off for that session - nothing breaks, but you will only see Island. Disable or remove one of them.

## BanzaiSland inside BANZAI UI

Every BANZAI UI download (ElvUI edition 1.6.0 and later, EllesmereUI edition 1.2.0 and later) contains a `BanzaiSland` folder next to its own folders. Installing or updating BANZAI UI installs or updates BanzaiSland too. Nothing else is needed.

**The standalone download and BANZAI UI use the same folder name.** WowUp and the CurseForge app therefore keep **one** `Interface\AddOns\BanzaiSland` folder - whichever was installed or updated last overwrites the other. The game only ever sees one BanzaiSland. Settings live in the same saved variables either way (`BanzaiSlandDB`, `BanzaiSlandCharDB`), so switching from one to the other keeps everything.

- **If you use BANZAI UI,** you can remove the standalone BanzaiSland from WowUp/CurseForge - your settings are kept. The standalone CurseForge project (1793377) is retired after 1.1.0 and gets no more updates; BANZAI UI brings the newer versions.
- **If BanzaiSland is missing after you removed the standalone** (an addon manager can delete the shared `BanzaiSland` folder when it removes the standalone entry), update, reinstall or repair BANZAI UI in the manager: that puts its BanzaiSland folder back. Your settings are not touched.
- **If an older BanzaiSland replaced a newer one** (for example the retired standalone re-installed over the copy from BANZAI UI), BanzaiSland says so once in chat at login. Update or reinstall BANZAI UI to get the newer copy back.
- **Two copies loaded at once** can only happen with a second copy under a different folder name. The copy that loads second stays off for that session and says so in one chat line. Keep one `BanzaiSland` folder.

## With an addon manager

BanzaiSland comes with BANZAI UI on CurseForge and WowUp. The standalone CurseForge listing stays available for 1.1.0 only. Otherwise use the manual steps below.

## Manual install

1. Close World of Warcraft completely.
2. Unzip the BanzaiSland package. You get one folder called `BanzaiSland`.
3. Replace the old addon folder in the selected client: `World of Warcraft\_retail_\Interface\AddOns\BanzaiSland` or `World of Warcraft\_forever_\Interface\AddOns\BanzaiSland`. Do not merge with a retired development build, which could leave old font files behind.
   You should see both TOCs directly inside the folder. Both clients select `BanzaiSland_Mainline.toc`; it declares interfaces `120107, 120105, 16001`.
4. Start the game. On the character screen, open **AddOns** and make sure **BanzaiSland** is ticked. If **Island** is also in the list, untick it.

## First start

- A thin, dark bar appears at the **top centre** of the screen: that is the island. It shows your experience (or reputation) and grows into cards when something happens.
- Nothing is configured yet, and nothing needs to be. BanzaiSland starts with the **Banzai Glass** material, the **Bamboo** chassis, the **Banzai** accent and the **BANZAI Default** display font (Shojumaru at 105%).
- Your settings are saved under BanzaiSland's own names (`BanzaiSlandDB` and `BanzaiSlandCharDB` in your `WTF` folder). BanzaiSland never reads or writes Island's saved settings, so you can try it without touching an existing Island setup.

## Opening the settings

Any of these:

- type `/banzaisland`
- type `/bsl`
- click **SLAND** in the BANZAI SLAND mark on the island's top edge

Useful commands:

| Command | Does |
|---|---|
| `/bsl` or `/banzaisland` | opens / closes the settings |
| `/bsl status` | prints the version, game version and look in chat |
| `/bsl preview` | opens the Preview page (made-up cards to look at the design) |
| `/bsl notice` | shows the "now included in BANZAI UI" notice again |

## BANZAI UI

BanzaiSland is included in BANZAI UI, but it does not need BANZAI UI to run. If you also run **BANZAI UI 1.3.8 or newer**, the two fit together: the BANZAI SLAND mark on the island becomes the single launcher for both - **BANZAI** opens BANZAI UI's settings, **SLAND** opens BanzaiSland's - and BANZAI UI's own small top-centre wordmark steps aside while BanzaiSland is showing the mark. See [BANZAI-INTEGRATION.md](BANZAI-INTEGRATION.md).

## Updating

Replace the `BanzaiSland` folder with the new one (or let your addon manager do it). Your settings and profiles are kept; nothing is reset by an update. If a saved display-font choice names a face that is no longer shipped, it becomes **BANZAI Default**.

## Removing

Delete the `BanzaiSland` folder. If you want a completely clean slate, also delete `BanzaiSlandDB.lua` and `BanzaiSlandCharDB.lua` from your `WTF\Account\<account>\SavedVariables` (and per-character) folders - this is optional.

## If something is off

[TROUBLESHOOTING.md](TROUBLESHOOTING.md) has the short list: the island not showing, the Island conflict line, settings not opening, fonts, BANZAI UI.
