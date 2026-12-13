-- BanzaiSland 1.1.0: BanzaiSland is now included in BANZAI UI.
--
-- Every BANZAI UI download (ElvUI edition 1.6.0 and later, EllesmereUI edition 1.2.0 and later) carries a
-- "BanzaiSland" folder. It is the same folder name as the standalone download, so WowUp / CurseForge keep
-- ONE copy in Interface\AddOns - whichever was installed or updated last. Settings are the same saved
-- variables either way (BanzaiSlandDB, BanzaiSlandCharDB), so nothing is lost when one copy replaces the other.
--
-- This file:
--   * shows a one-time notice (once per account, dismissible, never in combat) saying so;
--   * says once when an older BanzaiSland replaced a newer one that ran here before (for example the
--     retired standalone download overwriting the copy inside BANZAI UI).
-- Two small markers are kept in the account table BanzaiSlandDB (not profile settings, so a profile copy
-- or reset never touches them): `bundleNotice` (the notice was dismissed) and `lastVersion`.
local ADDON, ns = ...
if ns.Blocked then return end -- BanzaiSland: the original Island or another BanzaiSland copy is running (Guard.lua)
local L = ns.L

local Bundle = {}
ns.Bundle = Bundle

Bundle.NOTICE_ID = "1.1.0"
Bundle.TITLE = "BanzaiSland"
Bundle.NOTICE = "BanzaiSland is now included in BANZAI UI. If you use BANZAI UI, you can remove the standalone BanzaiSland from WowUp/CurseForge - your settings are kept."
Bundle.REPLACED = "BanzaiSland %s replaced version %s, which ran here before. Your settings are kept. If you use BANZAI UI, update or reinstall it to get its newer BanzaiSland back: the standalone download and BANZAI UI share the same BanzaiSland folder."
Bundle.DELAY = 6 -- seconds after login, so the notice does not land on the loading screen's heels

local function Account()
    local a = rawget(_G, "BanzaiSlandDB")
    return type(a) == "table" and a or nil
end
local function InCombat() return InCombatLockdown and InCombatLockdown() and true or false end

function Bundle.Seen()
    local a = Account()
    return a ~= nil and a.bundleNotice ~= nil
end

-- the player closed the notice: never show it again on this account
function Bundle.Dismiss()
    local a = Account()
    if a then a.bundleNotice = Bundle.NOTICE_ID end
    Bundle.pending = false
    if Bundle.frame then Bundle.frame:Hide() end
end

local function Label(parent, weight, size, color)
    if ns.Text then return ns.Text(parent, weight, size, color) end
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    return fs
end

local LIME = { 0.62, 1, 0.12 }

local function Build()
    if Bundle.frame then return Bundle.frame end
    local f = CreateFrame("Frame", "BanzaiSlandBundleNotice", UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetSize(440, 150)
    f:SetPoint("TOP", UIParent, "TOP", 0, -170)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)

    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0.03, 0.06, 0.04, 0.95)
    local edge = f:CreateTexture(nil, "BORDER")
    edge:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    edge:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    edge:SetHeight(2)
    edge:SetColorTexture(LIME[1], LIME[2], LIME[3], 0.9)

    local title = Label(f, "bold", 15, LIME)
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
    title:SetText(L[Bundle.TITLE])

    local body = Label(f, "medium", 12)
    body:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -40)
    body:SetPoint("RIGHT", f, "RIGHT", -16, 0)
    if body.SetWordWrap then body:SetWordWrap(true) end
    if body.SetJustifyH then body:SetJustifyH("LEFT") end
    body:SetText(L[Bundle.NOTICE])
    f.body = body

    local ok = CreateFrame("Button", "BanzaiSlandBundleNoticeOkay", f)
    ok:SetSize(96, 24)
    ok:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
    local okBg = ok:CreateTexture(nil, "BACKGROUND")
    okBg:SetAllPoints(ok)
    okBg:SetColorTexture(LIME[1], LIME[2], LIME[3], 0.22)
    local okText = Label(ok, "bold", 12, LIME)
    okText:SetPoint("CENTER", ok, "CENTER", 0, 0)
    okText:SetText(OKAY or "Okay")
    ok:SetScript("OnClick", Bundle.Dismiss)
    f.okay = ok

    local close = CreateFrame("Button", "BanzaiSlandBundleNoticeClose", f)
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)
    local x = Label(close, "bold", 14)
    x:SetPoint("CENTER", close, "CENTER", 0, 0)
    x:SetText("x")
    close:SetScript("OnClick", Bundle.Dismiss)
    f.close = close

    f:Hide()
    Bundle.frame = f
    return f
end

-- show the notice; force shows it again even when it was dismissed before (/bsl notice)
function Bundle.Show(force)
    if not force and Bundle.Seen() then return false, "seen" end
    if InCombat() then
        Bundle.pending = true
        return false, "combat"
    end
    local ok, f = pcall(Build)
    if not ok or not f then
        -- no frame could be made: the chat line is the notice
        ns.Print(L[Bundle.NOTICE])
        Bundle.Dismiss()
        return true, "chat"
    end
    Bundle.pending = false
    f:Show()
    return true, "shown"
end

-- an older BanzaiSland replaced a newer one in the same folder: say so once, then remember this version
function Bundle.CheckReplaced()
    local a = Account()
    if not a then return nil end
    local before = a.lastVersion
    local compare = ns.Guard and ns.Guard.CompareVersions
    local replaced = type(before) == "string" and compare and compare(ns.VERSION, before) == -1 or false
    if replaced then ns.Print(L[Bundle.REPLACED]:format(tostring(ns.VERSION), before)) end
    a.lastVersion = ns.VERSION
    return replaced
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        Bundle.CheckReplaced()
        if Bundle.Seen() then return end
        if C_Timer and C_Timer.After then
            C_Timer.After(Bundle.DELAY, function() Bundle.Show() end)
        else
            Bundle.Show()
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- a fight starts while it is open: put it away and bring it back afterwards
        if Bundle.frame and Bundle.frame:IsShown() then
            Bundle.frame:Hide()
            Bundle.pending = true
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if Bundle.pending and not Bundle.Seen() then Bundle.Show() end
    end
end)
