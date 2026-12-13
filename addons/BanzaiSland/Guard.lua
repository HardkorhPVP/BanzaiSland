-- BanzaiSland: the duplicate-addon guard.
-- BanzaiSland is a GPLv3 fork of Island (Devin / subtlegrind). The two addons watch the same game
-- events, replace the same pop-ups and arm the same hidden game buttons, so running both at once
-- would double every card and could leave either addon's saved settings half-written. When the
-- original Island is installed and enabled for this character, BanzaiSland says so once and does
-- nothing else this session: every module after this file starts with `if ns.Blocked then return end`.
--
-- The check runs while this file loads. Addon folders load in alphabetical order, so "BanzaiSland"
-- loads before "Island" and cannot see Island's globals yet; the addon list (C_AddOns) can be asked
-- about any addon at any time, loaded or not.
local ADDON, ns = ...
local L = ns.L

ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version"))
    or (GetAddOnMetadata and GetAddOnMetadata(ADDON, "Version")) or "1.1.0"

local ORIGINAL = "Island"

-- true when the original Island addon exists and is enabled for this character (or for all characters)
local function OriginalEnabled()
    local C = C_AddOns
    if C and C.DoesAddOnExist then
        local ok, exists = pcall(C.DoesAddOnExist, ORIGINAL)
        if ok and not exists then return false end
    elseif GetAddOnInfo then
        local ok, name = pcall(GetAddOnInfo, ORIGINAL)
        if not ok or not name then return false end
    else
        return false
    end
    local state
    if C and C.GetAddOnEnableState then
        local ok, s = pcall(C.GetAddOnEnableState, ORIGINAL, UnitName and UnitName("player") or nil)
        if ok then state = s end
    elseif GetAddOnEnableState then
        local ok, s = pcall(GetAddOnEnableState, UnitName and UnitName("player") or nil, ORIGINAL)
        if ok then state = s end
    end
    -- Enum.AddOnEnableState: 0 none, 1 some characters, 2 all. "Some" counts: it may be this one.
    if type(state) == "number" then return state > 0 end
    -- no enable state API: fall back to "is it loaded already" (it would not be yet, but be safe)
    local loaded = (C and C.IsAddOnLoaded or IsAddOnLoaded)
    if loaded then
        local ok, is = pcall(loaded, ORIGINAL)
        if ok and is then return true end
    end
    return false
end

ns.Guard = {}
ns.Guard.OriginalEnabled = OriginalEnabled
ns.Guard.WARNING = "BanzaiSland is a fork of Island and cannot run beside it. BanzaiSland stayed off this session: enable only one of the two addons (Island or BanzaiSland) and /reload."

-- 1.1.0: BanzaiSland also ships inside every BANZAI UI download, as the same "BanzaiSland" folder. WowUp
-- and CurseForge then put the standalone copy and the bundled copy in ONE folder (whichever was installed
-- last wins), so the game only ever sees one of them. The checks below cover what is left:
--   * a second copy under another folder name loaded in the same session: the copy that loads second
--     stays off, exactly like the Island guard, so cards are never doubled and the shared saved variables
--     are written by one copy only;
--   * an older copy replacing a newer one in the same folder: Bundle.lua says so once at login.
-- Versions compare as numbers ("1.10.0" is newer than "1.9.2"); a suffix ("1.1.0-RC1", "0.3.0-dev")
-- is older than the same numbers without one.
local function VersionParts(v)
    if type(v) ~= "string" then return nil end
    local a, b, c, rest = v:match("^%s*v?(%d+)%.?(%d*)%.?(%d*)(.*)$")
    if not a then return nil end
    return tonumber(a), tonumber(b) or 0, tonumber(c) or 0, rest:match("^%s*$") == nil
end

-- -1 when a is older than b, 1 when newer, 0 when the same; nil when either is not a version
function ns.Guard.CompareVersions(a, b)
    local a1, a2, a3, aSuffix = VersionParts(a)
    local b1, b2, b3, bSuffix = VersionParts(b)
    if not a1 or not b1 then return nil end
    if a1 ~= b1 then return a1 < b1 and -1 or 1 end
    if a2 ~= b2 then return a2 < b2 and -1 or 1 end
    if a3 ~= b3 then return a3 < b3 and -1 or 1 end
    if aSuffix ~= bSuffix then return aSuffix and -1 or 1 end
    return 0
end

ns.Guard.DUPLICATE = "Another copy of BanzaiSland (%s, version %s) is already running, so this copy (%s, version %s) stayed off this session. Keep only one BanzaiSland folder in Interface\\AddOns and /reload. BANZAI UI already includes BanzaiSland."
ns.Guard.OLDER = "1.0.x or older"

-- the copy of BanzaiSland that is already running this session, if any. 1.1.0 and later publish
-- BanzaiSlandLoaded below; 1.0.x published only the API table and the settings reader.
function ns.Guard.RunningCopy()
    local running = rawget(_G, "BanzaiSlandLoaded")
    if type(running) == "table" then
        return { addon = tostring(running.addon or "BanzaiSland"), version = tostring(running.version or ns.Guard.OLDER) }
    end
    -- (the real API table, with its Register function, not just any table of that name)
    local api = rawget(_G, "BanzaiSlandAPI")
    if (type(api) == "table" and type(rawget(api, "Register")) == "function") or type(rawget(_G, "BanzaiSlandSettings")) == "function" then
        return { addon = "BanzaiSland", version = ns.Guard.OLDER }
    end
    return nil
end

function ns.Guard.Evaluate()
    ns.Guard.running = nil
    if OriginalEnabled() then
        ns.Blocked = "island"
    else
        local running = ns.Guard.RunningCopy()
        if running then
            ns.Guard.running = running
            ns.Blocked = "duplicate"
        else
            ns.Blocked = nil
        end
    end
    return ns.Blocked
end

ns.Guard.Evaluate()

if ns.Blocked then
    -- say it once the chat frame exists; nothing else of BanzaiSland runs
    local message
    if ns.Blocked == "duplicate" then
        local r = ns.Guard.running
        message = L[ns.Guard.DUPLICATE]:format(r.addon, L[r.version], ADDON, tostring(ns.VERSION))
    else
        message = L[ns.Guard.WARNING]
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        print("|cff9eff1fBanzaiSland|r: " .. message)
    end)
else
    -- this copy runs: a second copy that loads later sees it and stays off
    BanzaiSlandLoaded = { addon = ADDON, version = ns.VERSION }
end
