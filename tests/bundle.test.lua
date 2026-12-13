-- 1.1.0: BanzaiSland included in BANZAI UI - the one-time notice, the version guard and the API version.
-- Run on a fresh account (no saved variables): luajit tests/harness/run.lua <addon> <toc> <flavor> 0 tests/bundle.test.lua
local ns, WOW, T = ...
local G = ns.Guard

-- version comparison (numbers, not text; a suffix is older than the same numbers without one)
T.eq(G.CompareVersions("1.1.0", "1.0.1"), 1, "1.1.0 newer than 1.0.1")
T.eq(G.CompareVersions("1.0.1", "1.1.0"), -1, "1.0.1 older than 1.1.0")
T.eq(G.CompareVersions("1.1.0", "1.1.0"), 0, "same version")
T.eq(G.CompareVersions("1.10.0", "1.9.2"), 1, "minor compared as a number")
T.eq(G.CompareVersions("2.0.0", "1.99.99"), 1, "major first")
T.eq(G.CompareVersions("1.1.1", "1.1.0"), 1, "patch compared")
T.eq(G.CompareVersions("1.1.0-RC1", "1.1.0"), -1, "a release candidate is older than the release")
T.eq(G.CompareVersions("1.1.0", "1.1.0-RC1"), 1, "the release is newer than its candidate")
T.eq(G.CompareVersions("1.1", "1.1.0"), 0, "a missing part counts as 0")
T.eq(G.CompareVersions("v1.1.0", "1.1.0"), 0, "a leading v is ignored")
T.eq(G.CompareVersions("0.3.0-dev", "1.0.0"), -1, "the development build is older")
T.eq(G.CompareVersions(nil, "1.0.0"), nil, "no version")
T.eq(G.CompareVersions("abc", "1.0.0"), nil, "not a version")

-- this copy runs and says so for a second copy
T.eq(ns.Blocked, nil, "not blocked")
T.eq(type(rawget(_G, "BanzaiSlandLoaded")), "table", "running copy published")
T.eq(BanzaiSlandLoaded.version, "1.1.0", "running copy version")
T.eq(BanzaiSlandLoaded.addon, "BanzaiSland", "running copy folder")

-- the API: release version for the UIs; the extension API version is unchanged
T.eq(BanzaiSlandAPI.version, 1, "extension API version stays 1")
T.eq(BanzaiSlandAPI.addonVersion, "1.1.0", "addon version exposed")
T.eq(BanzaiSlandAPI.GetAddonVersion(), "1.1.0", "GetAddonVersion")
T.ok(BanzaiSlandAPI.capabilities.addonVersion, "capability flag")
T.ok(BanzaiSlandAPI.IsAddonVersionAtLeast("1.1.0"), "at least its own version")
T.ok(BanzaiSlandAPI.IsAddonVersionAtLeast("1.0.1"), "at least an older version")
T.ok(not BanzaiSlandAPI.IsAddonVersionAtLeast("1.2.0"), "not a newer version")
T.ok(not BanzaiSlandAPI.IsAddonVersionAtLeast("junk"), "not a non-version")

-- a second copy loading in the same session stays off and says so once
local function SecondCopy(folder)
    local ns2 = { L = ns.L }
    local chunk = assert(loadfile(T.addonDir .. "/Guard.lua"))
    chunk(folder, ns2)
    return ns2
end
local framesBefore = #WOW.frames
local second = SecondCopy("BanzaiSland_Copy")
T.eq(second.Blocked, "duplicate", "second copy blocked")
T.eq(second.Guard.running.version, "1.1.0", "second copy sees the running version")
T.eq(BanzaiSlandLoaded.addon, "BanzaiSland", "the running copy stays published")
-- a 1.0.x copy (no marker, only the API table) counts as running too
local saved = BanzaiSlandLoaded
BanzaiSlandLoaded = nil
local third = SecondCopy("BanzaiSland_Old")
T.eq(third.Blocked, "duplicate", "copy beside a 1.0.x copy blocked")
T.eq(third.Guard.running.version, G.OLDER, "unknown older version named")
BanzaiSlandLoaded = saved
-- a table that merely has the API's name (no Register function) is not a running copy
local api, settings = BanzaiSlandAPI, BanzaiSlandSettings
BanzaiSlandLoaded, BanzaiSlandAPI, BanzaiSlandSettings = nil, { HostsBanzaiLauncher = function() end }, nil
local stub = SecondCopy("BanzaiSland_Stub")
T.eq(stub.Blocked, nil, "a stub API table does not block")
BanzaiSlandLoaded, BanzaiSlandAPI, BanzaiSlandSettings = saved, api, settings
-- with nothing running, a copy runs
BanzaiSlandLoaded, BanzaiSlandAPI, BanzaiSlandSettings = nil, nil, nil
local alone = SecondCopy("BanzaiSland_Alone")
T.eq(alone.Blocked, nil, "a lone copy runs")
BanzaiSlandLoaded, BanzaiSlandAPI, BanzaiSlandSettings = saved, api, settings

-- the notice: once per account, after login, never in combat
local B = ns.Bundle
T.ok(B, "bundle module loaded")
WOW.Login()
T.eq(BanzaiSlandDB.lastVersion, "1.1.0", "version remembered")
T.eq(#WOW.PrintsMatching("replaced version"), 0, "no replacement message on a fresh account")
T.eq(#WOW.PrintsMatching("Another copy of BanzaiSland"), 2, "each blocked copy warned once")
T.eq(WOW.Frame("BanzaiSlandBundleNotice"), nil, "notice waits for the login delay")
WOW.EnterCombat()
WOW.Step(1, 8)
T.eq(WOW.Frame("BanzaiSlandBundleNotice"), nil, "not built in combat")
T.ok(B.pending, "waits for the end of combat")
WOW.LeaveCombat()
local f = WOW.Frame("BanzaiSlandBundleNotice")
T.ok(f and f:IsShown(), "shown after combat")
T.eq(f and f.body:GetText(), B.NOTICE, "Darren's notice text")
T.match(B.NOTICE, "BanzaiSland is now included in BANZAI UI%.", "text starts as approved")
T.match(B.NOTICE, "your settings are kept%.$", "text ends as approved")
-- a fight starting while it is open puts it away, it comes back afterwards
WOW.EnterCombat()
T.ok(not f:IsShown(), "hidden when combat starts")
WOW.LeaveCombat()
T.ok(f:IsShown(), "back after combat")
T.eq(BanzaiSlandDB.bundleNotice, nil, "not marked seen until dismissed")
f.okay:Click()
T.ok(not f:IsShown(), "dismissed")
T.eq(BanzaiSlandDB.bundleNotice, "1.1.0", "marked seen on the account")
T.ok(B.Seen(), "seen")
-- next login: not again
WOW.Fire("PLAYER_LOGIN")
WOW.Step(1, 8)
T.ok(not f:IsShown(), "not shown again after it was dismissed")
T.eq(select(2, B.Show()), "seen", "Show refuses once seen")
-- /bsl notice shows it again on request; the close button dismisses
WOW.Slash("/bsl", "notice")
T.ok(f:IsShown(), "/bsl notice shows it again")
f.close:Click()
T.ok(not f:IsShown(), "close button dismisses")
-- the marker is account data, not a profile setting: a profile reset keeps it
T.ok(not ns.Profiles.IsProfileKey("bundleNotice"), "bundleNotice is not a profile key")
T.ok(not ns.Profiles.IsProfileKey("lastVersion"), "lastVersion is not a profile key")
ns.Profiles.Reset()
T.eq(BanzaiSlandDB.bundleNotice, "1.1.0", "profile reset keeps the marker")

-- an older copy replacing a newer one says so once; the same or a newer version says nothing
BanzaiSlandDB.lastVersion = "1.2.0"
T.eq(B.CheckReplaced(), true, "older copy detected")
T.eq(#WOW.PrintsMatching("BanzaiSland 1%.1%.0 replaced version 1%.2%.0"), 1, "replacement message printed")
T.eq(BanzaiSlandDB.lastVersion, "1.1.0", "version remembered after the message")
T.eq(B.CheckReplaced(), false, "said once")
BanzaiSlandDB.lastVersion = "1.0.1"
T.eq(B.CheckReplaced(), false, "an upgrade is not a replacement")
T.eq(#WOW.PrintsMatching("replaced version"), 1, "no further messages")
T.eq(#WOW.secureAttributeWrites, 0, "no secure attributes written")
