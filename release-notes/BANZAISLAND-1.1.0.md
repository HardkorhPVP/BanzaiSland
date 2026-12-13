# BanzaiSland 1.1.0 - now included in BANZAI UI

**BanzaiSland is now included in BANZAI UI** (ElvUI edition 1.6.0 and EllesmereUI edition 1.2.0 and later). Every
BANZAI UI download carries the `BanzaiSland` folder, so BANZAI UI players get BanzaiSland and its updates with BANZAI
UI. This is the last release of the standalone CurseForge project (1793377); after it, BanzaiSland is released only
inside BANZAI UI.

- **One-time notice.** Once per account, a few seconds after login and never in combat, a small dismissible window
  says: "BanzaiSland is now included in BANZAI UI. If you use BANZAI UI, you can remove the standalone BanzaiSland
  from WowUp/CurseForge - your settings are kept." Click **Okay** or **x** and it does not come back. `/bsl notice`
  shows it again.
- **Settings are kept.** The saved variables are unchanged (`BanzaiSlandDB`, `BanzaiSlandCharDB`). The standalone and
  the bundled copy are the same addon with the same settings.
- **Same folder, one copy.** The standalone download and BANZAI UI both install a folder named `BanzaiSland`, so
  WowUp and the CurseForge app keep **one** copy in `Interface\AddOns` - whichever was installed or updated last. The
  game therefore never loads two copies from these managers.
- **Version guard.** If two copies are ever loaded at once (a second copy under another folder name), the copy that
  loads second stays off for the session and says so in one chat line, the same way BanzaiSland already treats the
  original Island addon. If an older BanzaiSland replaces a newer one that ran before (for example the standalone
  download overwriting the copy inside BANZAI UI), BanzaiSland says so once at login and suggests updating or
  reinstalling BANZAI UI. Nothing is reset.
- **For BANZAI UI and other addons:** `BanzaiSlandAPI.addonVersion` (also `BanzaiSlandAPI.GetAddonVersion()` and
  `BanzaiSlandAPI.IsAddonVersionAtLeast("x.y.z")`, capability `addonVersion`) give BanzaiSland's own version.
  `BanzaiSlandAPI.version` stays the extension API version **1**, so existing extensions keep working.
- **Clients:** Retail 12.1.7 and 12.1.5 (Interface 120107, 120105) and Forever 1.60.1 (Interface 16001), one source
  tree. Both TOCs declare all three; both clients select `BanzaiSland_Mainline.toc`.
- **Metadata:** the TOC website is https://hardkorhpvp.cloud. Wago is retired: the TOCs no longer carry a Wago ID and
  releases go to GitHub and CurseForge only.
- Everything else - cards, bubbles, prompts, looks, fonts, profiles, launcher - is unchanged from 1.0.1.

Discord: https://discord.gg/edwwzTbWBd · Website: https://hardkorhpvp.cloud

## Offline validation

- Lua simulations (LuaJIT stand-in of the client) for Retail and Forever through both TOCs: upgrade from 1.0.1
  settings (37 assertions), BANZAI UI notice and version guard (63), Island guard (8) - all passed; every addon Lua
  file compiles; TOC/workflow checks passed.
- Five targeted mutants of the version guard: all five detected by the tests.
- No real-client test of 1.1.0 yet: the new Interface 120107 and the notice window have not been seen in a live
  client.

BanzaiSland is a GPLv3 fork of Island by Devin/subtlegrind. It is independently maintained and is not supported by
the upstream Island author.
