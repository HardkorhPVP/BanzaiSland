-- BanzaiSland offline tests: a World of Warcraft client stand-in for LuaJIT (Lua 5.1, as the game).
-- Frames record what the addon does to them (points, sizes, textures, colours, scripts, events) so the
-- tests can check the result; unknown widget methods are accepted and counted (WOW.unknownMethods) so
-- the harness never hides a real error behind a missing stub by throwing on it. Unknown C_* namespaces
-- answer with tables of functions that return nothing. Everything else that the addon reaches for
-- must exist here, or the test fails loudly, which is the point.
local WOW = { flavor = "retail", clock = 1000, timers = {}, frames = {}, named = {}, prints = {}, unknownMethods = {},
    combat = false, addons = {}, events = {}, sounds = {}, hooks = {}, secureAttributeWrites = {} }
_G.WOW = WOW

-- ---------------------------------------------------------------- Lua additions the client makes
strsplit = function(sep, s, n)
    local out = {}
    for piece in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = piece end
    return unpack(out)
end
strjoin = function(sep, ...) return table.concat({ ... }, sep) end
strtrim = function(s, chars) chars = chars or "%s" return (s:gsub("^[" .. chars .. "]+", ""):gsub("[" .. chars .. "]+$", "")) end
strlower, strupper, strfind, strsub, strlen, strrep, strmatch, strbyte, strchar = string.lower, string.upper, string.find, string.sub, string.len, string.rep, string.match, string.byte, string.char
format, gsub, gmatch = string.format, string.gsub, string.gmatch
tinsert, tremove, sort = table.insert, table.remove, table.sort
floor, ceil, abs, min, max, mod, sqrt = math.floor, math.ceil, math.abs, math.min, math.max, math.fmod, math.sqrt
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
table.wipe = wipe
function tContains(t, v) for _, x in pairs(t) do if x == v then return true end end return false end
function tIndexOf(t, v) for i, x in ipairs(t) do if x == v then return i end end return nil end
function CopyTable(t) local c = {} for k, v in pairs(t) do c[k] = type(v) == "table" and CopyTable(v) or v end return c end
function Mixin(o, ...) for i = 1, select("#", ...) do for k, v in pairs(select(i, ...)) do o[k] = v end end return o end
function CreateFromMixins(...) return Mixin({}, ...) end
function SecondsToTime(s) return string.format("%d sec", s or 0) end
function BreakUpLargeNumbers(n) return tostring(n) end
function GetCoinTextureString(c) return tostring(c) .. "c" end
function securecall(f, ...) return f(...) end
function issecure() return true end
function issecurevariable() return true end
function forceinsecure() end
function geterrorhandler() return function(e) error(e, 2) end end
function seterrorhandler() end
function debugstack() return "" end
function hooksecurefunc(a, b, c)
    local t, name, fn = a, b, c
    if type(a) == "string" then t, name, fn = _G, a, b end
    local orig = t[name]
    if type(orig) ~= "function" then error("hooksecurefunc: no function " .. tostring(name)) end
    t[name] = function(...) local r = { orig(...) } fn(...) return unpack(r) end
    WOW.hooks[#WOW.hooks + 1] = name
end
function CreateColor(r, g, b, a)
    local c = { r = r, g = g, b = b, a = a or 1 }
    function c:GetRGBA() return self.r, self.g, self.b, self.a end
    function c:GetRGB() return self.r, self.g, self.b end
    function c:SetRGBA(r2, g2, b2, a2) self.r, self.g, self.b, self.a = r2, g2, b2, a2 end
    function c:GenerateHexColor() return string.format("ff%02x%02x%02x", self.r * 255, self.g * 255, self.b * 255) end
    function c:WrapTextInColorCode(s) return "|c" .. self:GenerateHexColor() .. s .. "|r" end
    return c
end
function CreateColorFromHexString(h) return CreateColor(1, 1, 1, 1) end

-- the chat
function print(...)
    local t = {}
    for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
    WOW.prints[#WOW.prints + 1] = table.concat(t, " ")
end

-- ---------------------------------------------------------------- widgets
local Methods = {}
local function NewObject(kind, name, parent, template)
    local o = { __kind = kind, __name = name, __parent = parent, __template = template, __shown = true, __alpha = 1,
        __scale = 1, __level = parent and ((parent.__level or 1) + 1) or 1, __strata = parent and parent.__strata or "MEDIUM",
        __points = {}, __scripts = {}, __events = {}, __children = {}, __regions = {}, __attributes = {}, __textures = {},
        __w = 0, __h = 0 }
    if template and template:find("Secure") then o.__secure = true end
    setmetatable(o, { __index = function(t, k)
        local m = Methods[k]
        if m then return m end
        if type(k) == "string" and k:match("^%u") then
            WOW.unknownMethods[k] = (WOW.unknownMethods[k] or 0) + 1
            local stub = function() return nil end
            rawset(t, k, stub)
            return stub
        end
        return nil
    end })
    if parent and parent.__children then parent.__children[#parent.__children + 1] = o end
    if name then _G[name] = o WOW.named[name] = o end
    WOW.frames[#WOW.frames + 1] = o
    return o
end
WOW.NewObject = NewObject

-- identity / hierarchy
function Methods:GetName() return self.__name end
function Methods:GetParent() return self.__parent end
function Methods:SetParent(p) self.__parent = p end
function Methods:GetObjectType() return self.__kind end
function Methods:IsObjectType(k) return self.__kind == k or (k == "Frame" and self.__kind ~= "Texture" and self.__kind ~= "FontString") end
function Methods:GetChildren() return unpack(self.__children) end
function Methods:GetNumChildren() return #self.__children end
function Methods:GetRegions() return unpack(self.__regions) end
function Methods:GetNumRegions() return #self.__regions end
function Methods:IsForbidden() return false end
function Methods:IsProtected() return self.__secure or false, false end
function Methods:CanChangeProtectedState() return not WOW.combat end
-- strata / level / scale / alpha
function Methods:SetFrameStrata(s) self.__strata = s end
function Methods:GetFrameStrata() return self.__strata end
function Methods:SetFrameLevel(l) self.__level = l end
function Methods:GetFrameLevel() return self.__level or 1 end
function Methods:SetToplevel() end
function Methods:Raise() end
function Methods:SetScale(s) self.__scale = s end
function Methods:GetScale() return self.__scale or 1 end
function Methods:GetEffectiveScale()
    local s, p = self.__scale or 1, self.__parent
    while p do s = s * (p.__scale or 1) p = p.__parent end
    return s
end
function Methods:SetAlpha(a) self.__alpha = a end
function Methods:GetAlpha() return self.__alpha or 1 end
function Methods:SetIgnoreParentAlpha(v) self.__ignoreParentAlpha = v end
-- show / hide
function Methods:Show() self.__shown = true end
function Methods:Hide() self.__shown = false end
function Methods:SetShown(v) self.__shown = v and true or false end
function Methods:IsShown() return self.__shown end
function Methods:IsVisible()
    local f = self
    while f do if not f.__shown then return false end f = f.__parent end
    return true
end
-- geometry
function Methods:SetSize(w, h) self.__w, self.__h = w, h end
function Methods:SetWidth(w) self.__w = w end
function Methods:SetHeight(h) self.__h = h end
local function size(self)
    if self.__allPoints and type(self.__allPoints) == "table" then return self.__allPoints:GetSize() end
    if (self.__w == 0 or self.__h == 0) and #self.__points >= 2 then
        -- four edges (TOP / BOTTOM on one frame, LEFT / RIGHT on another): each pair gives one dimension
        local by = {}
        for _, pt in ipairs(self.__points) do by[pt[1]] = pt end
        if by.TOP and by.BOTTOM and by.LEFT and by.RIGHT then
            local w = self.__w ~= 0 and self.__w or 0
            local h = self.__h ~= 0 and self.__h or 0
            if type(by.LEFT[2]) == "table" and by.LEFT[2] == by.RIGHT[2] then w = math.max(0, (by.LEFT[2]:GetWidth()) - (by.LEFT[4] or 0) + (by.RIGHT[4] or 0)) end
            if type(by.TOP[2]) == "table" and by.TOP[2] == by.BOTTOM[2] then h = math.max(0, (by.TOP[2]:GetHeight()) + (by.TOP[5] or 0) - (by.BOTTOM[5] or 0)) end
            return w, h
        end
        -- two opposite points on the same relative frame: the size follows that frame
        local a, b = self.__points[1], self.__points[2]
        if a[2] == b[2] and type(a[2]) == "table" then
            local rw, rh = a[2]:GetSize()
            local w = self.__w ~= 0 and self.__w or math.max(0, rw - math.abs(a[4] or 0) - math.abs(b[4] or 0))
            local h = self.__h ~= 0 and self.__h or math.max(0, rh - math.abs(a[5] or 0) - math.abs(b[5] or 0))
            return w, h
        end
    end
    -- an unsized font string is as big as its text (WoW gives it the string's rect)
    if self.__kind == "FontString" and (self.__w or 0) == 0 and (self.__h or 0) == 0 and #self.__points <= 1 then
        return self:GetStringWidth(), self:GetStringHeight()
    end
    return self.__w or 0, self.__h or 0
end
function Methods:GetSize() return size(self) end
function Methods:GetWidth() return (size(self)) end
function Methods:GetHeight() local _, h = size(self) return h end
function Methods:GetRect() return 0, 0, size(self) end
function Methods:SetPoint(p, rel, relP, x, y)
    if type(rel) == "number" then x, y, rel, relP = rel, relP, nil, nil end
    if type(rel) == "string" then rel = _G[rel] end
    if type(relP) == "number" then x, y, relP = relP, x, nil end
    self.__points[#self.__points + 1] = { p, rel or self.__parent, relP or p, x or 0, y or 0 }
end
function Methods:ClearAllPoints() self.__points = {} self.__allPoints = nil end
function Methods:SetAllPoints(rel) self.__allPoints = rel or self.__parent or true end
function Methods:GetPoint(i) local p = self.__points[i or 1] if p then return unpack(p) end end
function Methods:GetNumPoints() return #self.__points end
function Methods:IsRectValid() return true end
function Methods:GetLeft() return 100 end
function Methods:GetRight() return 100 + self:GetWidth() end
function Methods:GetTop() return 700 end
function Methods:GetBottom() return 700 - self:GetHeight() end
function Methods:GetCenter() return 100 + self:GetWidth() / 2, 700 - self:GetHeight() / 2 end
function Methods:SetClampedToScreen(v) self.__clamped = v end
function Methods:SetClampRectInsets() end
function Methods:SetMovable(v) self.__movable = v end
function Methods:SetResizable(v) end
function Methods:SetUserPlaced(v) end
function Methods:StartMoving() self.__moving = true end
function Methods:StopMovingOrSizing() self.__moving = false end
function Methods:SetClipsChildren(v) self.__clips = v end
function Methods:SetHitRectInsets() end
function Methods:SetPropagateMouseClicks() end
function Methods:SetPropagateMouseMotion() end
-- mouse / keyboard
function Methods:EnableMouse(v) self.__mouse = v and true or false end
function Methods:IsMouseEnabled() return self.__mouse or false end
function Methods:EnableMouseWheel(v) self.__wheel = v and true or false end
function Methods:EnableKeyboard(v) self.__keyboard = v and true or false end
function Methods:SetPropagateKeyboardInput() end
function Methods:IsMouseOver() return self.__mouseOver or false end
function Methods:RegisterForDrag() end
function Methods:RegisterForClicks(...) self.__clicks = { ... } end
function Methods:Enable() self.__enabled = true end
function Methods:Disable() self.__enabled = false end
function Methods:SetEnabled(v) self.__enabled = v and true or false end
function Methods:IsEnabled() return self.__enabled ~= false end
function Methods:Click() local s = self.__scripts.OnClick if s then s(self, "LeftButton") end end
-- scripts / events
function Methods:SetScript(k, f) self.__scripts[k] = f end
function Methods:GetScript(k) return self.__scripts[k] end
function Methods:HasScript(k) return true end
function Methods:HookScript(k, f)
    local prev = self.__scripts[k]
    self.__scripts[k] = prev and function(...) prev(...) f(...) end or f
end
function Methods:RegisterEvent(e) self.__events[e] = true WOW.events[e] = true return true end
function Methods:RegisterUnitEvent(e) self.__events[e] = true WOW.events[e] = true return true end
function Methods:UnregisterEvent(e) self.__events[e] = nil end
function Methods:UnregisterAllEvents() self.__events = {} end
function Methods:IsEventRegistered(e) return self.__events[e] == true end
-- attributes (secure buttons)
function Methods:SetAttribute(k, v)
    if self.__secure and WOW.combat then
        WOW.secureAttributeWrites[#WOW.secureAttributeWrites + 1] = { frame = self.__name, key = k }
        error("ADDON_ACTION_BLOCKED: SetAttribute on a protected frame in combat")
    end
    self.__attributes[k] = v
end
function Methods:GetAttribute(k) return self.__attributes[k] end
function Methods:SetID(i) self.__id = i end
function Methods:GetID() return self.__id or 0 end
-- regions
function Methods:CreateTexture(name, layer, template, sub)
    local t = NewObject("Texture", name, self)
    t.__layer, t.__sub = layer or "ARTWORK", sub or 0
    self.__regions[#self.__regions + 1] = t
    self.__textures[#self.__textures + 1] = t
    return t
end
function Methods:CreateMaskTexture(name) local t = NewObject("MaskTexture", name, self) return t end
function Methods:CreateFontString(name, layer, template)
    local fs = NewObject("FontString", name, self)
    fs.__layer, fs.__text, fs.__font, fs.__fontSize = layer or "OVERLAY", "", STANDARD_TEXT_FONT, 12
    fs.__textColor = { 1, 1, 1, 1 }
    self.__regions[#self.__regions + 1] = fs
    return fs
end
function Methods:CreateLine() return NewObject("Line", nil, self) end
function Methods:CreateAnimationGroup()
    local g = NewObject("AnimationGroup", nil, self)
    g.__anims = {}
    return g
end
function Methods:CreateAnimation(kind) local a = NewObject(kind or "Animation", nil, self) self.__anims[#self.__anims + 1] = a return a end
function Methods:Play() self.__playing = true end
function Methods:Stop() self.__playing = false end
function Methods:Finish() self.__playing = false end
function Methods:IsPlaying() return self.__playing or false end
function Methods:SetLooping() end
function Methods:SetDuration(d) self.__duration = d end
function Methods:SetOrder() end
function Methods:SetFromAlpha() end
function Methods:SetToAlpha() end
function Methods:SetSmoothing() end
-- texture
function Methods:SetTexture(path, wrapH, wrapV, filter) self.__path, self.__wrapH, self.__wrapV, self.__filter = path, wrapH, wrapV, filter return true end
function Methods:GetTexture() return self.__path end
function Methods:SetAtlas(a) self.__atlas = a end
function Methods:SetColorTexture(r, g, b, a) self.__path = "COLOR" self.__color = { r, g, b, a or 1 } end
function Methods:SetTexCoord(...) self.__coords = { ... } end
function Methods:GetTexCoord() if self.__coords then return unpack(self.__coords) end return 0, 0, 0, 1, 1, 0, 1, 1 end
function Methods:SetVertexColor(r, g, b, a) self.__color = { r, g, b, a or 1 } self.__gradient = nil end
function Methods:GetVertexColor() local c = self.__color or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function Methods:SetGradient(o, from, to) self.__gradient = { o, from, to } end
function Methods:SetDesaturated(v) self.__desaturated = v end
function Methods:SetBlendMode(m) self.__blend = m end
function Methods:SetDrawLayer(l, s) self.__layer, self.__sub = l, s end
function Methods:GetDrawLayer() return self.__layer, self.__sub end
function Methods:SetSnapToPixelGrid(v) self.__snap = v end
function Methods:SetTexelSnappingBias(v) self.__bias = v end
function Methods:SetRotation(r) self.__rotation = r end
function Methods:AddMaskTexture(m) self.__masks = self.__masks or {} self.__masks[#self.__masks + 1] = m end
function Methods:SetMask(p) self.__mask = p end
function Methods:SetHorizTile() end
function Methods:SetVertTile() end
function Methods:SetPortraitTexture() end
function Methods:SetPortraitToUnit() end
-- font string
function Methods:SetFont(path, size, flags)
    if not path or path == "" then return false end
    self.__font, self.__fontSize, self.__fontFlags = path, size, flags
    return true
end
function Methods:GetFont() return self.__font, self.__fontSize, self.__fontFlags end
function Methods:SetFontObject(o) self.__fontObject = o end
function Methods:SetText(t) self.__text = t == nil and "" or tostring(t) end
function Methods:SetFormattedText(f, ...) self.__text = string.format(f, ...) end
function Methods:GetText() return self.__text or "" end
function Methods:SetTextColor(r, g, b, a) self.__textColor = { r, g, b, a or 1 } end
function Methods:GetTextColor() local c = self.__textColor return c[1], c[2], c[3], c[4] end
function Methods:SetJustifyH(j) self.__justifyH = j end
function Methods:SetJustifyV(j) self.__justifyV = j end
function Methods:GetJustifyH() return self.__justifyH or "LEFT" end
function Methods:SetWordWrap(v) self.__wrap = v end
function Methods:SetNonSpaceWrap(v) end
function Methods:SetMaxLines(n) self.__maxLines = n end
function Methods:SetShadowOffset() end
function Methods:SetShadowColor() end
function Methods:SetSpacing() end
function Methods:SetIndentedWordWrap() end
function Methods:GetStringWidth() return #(self.__text or "") * (self.__fontSize or 12) * 0.55 end
function Methods:GetStringHeight() local lines = select(2, (self.__text or ""):gsub("\n", "")) + 1 return lines * (self.__fontSize or 12) * 1.2 end
function Methods:GetWrappedWidth() return self:GetStringWidth() end
function Methods:GetNumLines() return 1 end
function Methods:IsTruncated() return false end
function Methods:GetUnboundedStringWidth() return self:GetStringWidth() end
-- edit box / slider / checkbox / status bar
function Methods:SetAutoFocus() end
function Methods:SetMultiLine() end
function Methods:SetMaxLetters() end
function Methods:SetCursorPosition() end
function Methods:ClearFocus() end
function Methods:SetFocus() end
function Methods:HasFocus() return false end
function Methods:SetTextInsets() end
function Methods:SetNumber(n) self.__text = tostring(n) end
function Methods:GetNumber() return tonumber(self.__text) or 0 end
function Methods:SetMinMaxValues(a, b) self.__min, self.__max = a, b end
function Methods:GetMinMaxValues() return self.__min or 0, self.__max or 1 end
function Methods:SetValue(v) self.__value = v end
function Methods:GetValue() return self.__value or 0 end
function Methods:SetValueStep() end
function Methods:SetObeyStepOnDrag() end
function Methods:SetOrientation() end
function Methods:SetStatusBarTexture(t) self.__barTexture = t end
function Methods:GetStatusBarTexture() self.__fill = self.__fill or NewObject("Texture", nil, self) return self.__fill end
function Methods:SetStatusBarColor(r, g, b, a) self.__barColor = { r, g, b, a } end
function Methods:SetChecked(v) self.__checked = v end
function Methods:GetChecked() return self.__checked or false end
function Methods:SetNormalTexture() end
function Methods:SetHighlightTexture() end
function Methods:SetPushedTexture() end
function Methods:SetDisabledTexture() end
function Methods:GetNormalTexture() return NewObject("Texture", nil, self) end
function Methods:SetNormalFontObject() end
function Methods:SetHighlightFontObject() end
function Methods:SetDisabledFontObject() end
function Methods:GetFontString() self.__fs = self.__fs or self:CreateFontString() return self.__fs end
function Methods:SetMotionScriptsWhileDisabled() end
function Methods:SetBackdrop(b) self.__backdrop = b end
function Methods:SetBackdropColor(r, g, b, a) self.__backdropColor = { r, g, b, a } end
function Methods:SetBackdropBorderColor(r, g, b, a) self.__backdropBorderColor = { r, g, b, a } end
function Methods:SetScrollChild(c) self.__scrollChild = c end
function Methods:GetScrollChild() return self.__scrollChild end
function Methods:SetVerticalScroll(v) self.__scroll = v end
function Methods:GetVerticalScroll() return self.__scroll or 0 end
function Methods:GetVerticalScrollRange() return 0 end
function Methods:UpdateScrollChildRect() end
function Methods:SetHorizontalScroll() end
-- model / cooldown / message frame
function Methods:SetUnit() end
function Methods:SetCooldown() end
function Methods:SetDrawEdge() end
function Methods:SetHideCountdownNumbers() end
function Methods:AddMessage(msg) self.__messages = self.__messages or {} self.__messages[#self.__messages + 1] = msg end
function Methods:Clear() self.__messages = {} end
function Methods:SetFading() end
function Methods:SetFadeDuration() end
function Methods:SetTimeVisible() end
function Methods:SetInsertMode() end
-- tooltip
function Methods:SetOwner(o, a) self.__owner, self.__anchor = o, a self.__lines = {} end
function Methods:GetOwner() return self.__owner end
function Methods:IsOwned(o) return self.__owner == o end
function Methods:AddLine(t) self.__lines = self.__lines or {} self.__lines[#self.__lines + 1] = t end
function Methods:AddDoubleLine(a, b) self:AddLine(tostring(a) .. " " .. tostring(b)) end
function Methods:ClearLines() self.__lines = {} end
function Methods:NumLines() return #(self.__lines or {}) end
function Methods:SetHyperlink() end
function Methods:SetItemByID() end
function Methods:SetSpellByID() end
function Methods:SetLootRollItem() end
function Methods:SetInventoryItem() end
function Methods:SetBagItem() end
function Methods:SetUnitAura() end
function Methods:SetUnitBuff() end
function Methods:SetPadding() end
function Methods:FadeOut() self.__shown = false end

-- ---------------------------------------------------------------- the client API
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
UNIT_NAME_FONT = STANDARD_TEXT_FONT
DAMAGE_TEXT_FONT = STANDARD_TEXT_FONT
RAID_CLASS_COLORS = {}
-- the game's class colours (Blizzard's RAID_CLASS_COLORS), exact
for token, hex in pairs({ WARRIOR = "c69b6d", PALADIN = "f48cba", HUNTER = "aad372", ROGUE = "fff468", PRIEST = "ffffff", DEATHKNIGHT = "c41e3a", SHAMAN = "0070dd",
    MAGE = "3fc7eb", WARLOCK = "8788ee", MONK = "00ff98", DRUID = "ff7c0a", DEMONHUNTER = "a330c9", EVOKER = "33937f" }) do
    local r, g, b = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
    RAID_CLASS_COLORS[token] = CreateColor(r, g, b, 1)
    RAID_CLASS_COLORS[token].colorStr = "ff" .. hex
end
C_ClassColor = { GetClassColor = function(t) return RAID_CLASS_COLORS[t] end }
LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", MAGE = "Mage", SHAMAN = "Shaman" }
LOCALIZED_CLASS_NAMES_FEMALE = LOCALIZED_CLASS_NAMES_MALE
ITEM_QUALITY_COLORS = {}
for q = 0, 8 do ITEM_QUALITY_COLORS[q] = { r = 1, g = 1, b = 1, hex = "|cffffffff", color = CreateColor(1, 1, 1, 1) } end
FACTION_ALLIANCE, FACTION_HORDE = "Alliance", "Horde"
MAX_PLAYER_LEVEL = 80
MAX_PLAYER_LEVEL_TABLE = { [0] = 60, 70, 80, 85, 90, 100, 110, 120, 60, 70, 80 }
LE_EXPANSION_LEVEL_CURRENT = 10
GetMaxLevelForPlayerExpansion = function() return MAX_PLAYER_LEVEL end
GetMaxLevelForLatestExpansion = GetMaxLevelForPlayerExpansion
GetMaxPlayerLevel = GetMaxLevelForPlayerExpansion
UIParent = NewObject("Frame", "UIParent")
UIParent:SetSize(1920, 1080)
WorldFrame = NewObject("Frame", "WorldFrame")
Minimap = NewObject("Frame", "Minimap", UIParent)
Minimap:SetSize(140, 140)
MinimapCluster = NewObject("Frame", "MinimapCluster", UIParent)
GameTooltip = NewObject("GameTooltip", "GameTooltip", UIParent)
ItemRefTooltip = NewObject("GameTooltip", "ItemRefTooltip", UIParent)
ChatFrame1 = NewObject("ScrollingMessageFrame", "ChatFrame1", UIParent)
DEFAULT_CHAT_FRAME = ChatFrame1
ChatFrame1EditBox = NewObject("EditBox", "ChatFrame1EditBox", UIParent)
MainMenuBar = NewObject("Frame", "MainMenuBar", UIParent)
MainMenuExpBar = NewObject("StatusBar", "MainMenuExpBar", UIParent)
ReputationWatchBar = NewObject("StatusBar", "ReputationWatchBar", UIParent)
StatusTrackingBarManager = NewObject("Frame", "StatusTrackingBarManager", UIParent)
MainStatusTrackingBarContainer = NewObject("Frame", "MainStatusTrackingBarContainer", UIParent)
SecondaryStatusTrackingBarContainer = NewObject("Frame", "SecondaryStatusTrackingBarContainer", UIParent)
GroupLootContainer = NewObject("Frame", "GroupLootContainer", UIParent)
AlertFrame = NewObject("Frame", "AlertFrame", UIParent)
UIErrorsFrame = NewObject("MessageFrame", "UIErrorsFrame", UIParent)
ZoneTextFrame = NewObject("Frame", "ZoneTextFrame", UIParent)
SubZoneTextFrame = NewObject("Frame", "SubZoneTextFrame", UIParent)
RaidWarningFrame = NewObject("MessageFrame", "RaidWarningFrame", UIParent)
TalkingHeadFrame = NewObject("Frame", "TalkingHeadFrame", UIParent)
for _, key in ipairs({ "MainFrame", "NameFrame", "TextFrame", "BackgroundFrame", "PortraitFrame" }) do
    TalkingHeadFrame[key] = NewObject("Frame", nil, TalkingHeadFrame)
end
TalkingHeadFrame.MainFrame.CloseButton = NewObject("Button", nil, TalkingHeadFrame.MainFrame)
TalkingHeadFrame.MainFrame.Model = NewObject("PlayerModel", nil, TalkingHeadFrame.MainFrame)
TalkingHeadFrame:Hide()
LFGDungeonReadyDialog = NewObject("Frame", "LFGDungeonReadyDialog", UIParent)
LFGDungeonReadyPopup = NewObject("Frame", "LFGDungeonReadyPopup", UIParent)
ReadyCheckFrame = NewObject("Frame", "ReadyCheckFrame", UIParent)
ReadyCheckFrameYesButton = NewObject("Button", "ReadyCheckFrameYesButton", ReadyCheckFrame)
ReadyCheckFrameNoButton = NewObject("Button", "ReadyCheckFrameNoButton", ReadyCheckFrame)
StaticPopupDialogs = {}
UISpecialFrames = {}
SlashCmdList = {}
for i = 1, 4 do
    _G["StaticPopup" .. i] = NewObject("Frame", "StaticPopup" .. i, UIParent)
    for _, b in ipairs({ "Button1", "Button2", "Button3", "Button4" }) do _G["StaticPopup" .. i .. b] = NewObject("Button", "StaticPopup" .. i .. b, _G["StaticPopup" .. i]) end
    _G["StaticPopup" .. i .. "Text"] = _G["StaticPopup" .. i]:CreateFontString("StaticPopup" .. i .. "Text")
    _G["StaticPopup" .. i]:Hide()
end
for i = 1, 4 do
    _G["GroupLootFrame" .. i] = NewObject("Frame", "GroupLootFrame" .. i, UIParent)
    for _, b in ipairs({ "NeedButton", "GreedButton", "PassButton", "DisenchantButton" }) do
        _G["GroupLootFrame" .. i .. b] = NewObject("Button", "GroupLootFrame" .. i .. b, _G["GroupLootFrame" .. i])
    end
    _G["GroupLootFrame" .. i]:Hide()
end
function StaticPopup_Show(which, ...) WOW.popups = WOW.popups or {} WOW.popups[#WOW.popups + 1] = which return StaticPopup1 end
function StaticPopup_Hide(which) end
function StaticPopup_Visible(which) return nil end
function StaticPopup_FindVisible() return nil end
function StaticPopupSpecial_Hide() end
function FCF_GetCurrentChatFrame() return ChatFrame1 end
function ChatEdit_GetActiveWindow() return nil end
function ChatFrame_OpenChat() end
function ToggleDropDownMenu() end
function CloseDropDownMenus() end
function PlaySound(id) WOW.sounds[#WOW.sounds + 1] = id end
function PlaySoundFile(path) WOW.sounds[#WOW.sounds + 1] = path end
SOUNDKIT = setmetatable({}, { __index = function(_, k) return 1000 end })
function GetTime() return WOW.clock end
function GetServerTime() return 1700000000 + math.floor(WOW.clock) end
function GetFramerate() return 60 end
function GetLocale() return WOW.locale or "enUS" end
function GetCVar(k) return WOW.cvars and WOW.cvars[k] or "0" end
function GetCVarBool(k) return false end
function SetCVar(k, v) WOW.cvars = WOW.cvars or {} WOW.cvars[k] = v end
function GetPhysicalScreenSize() return 1920, 1080 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function GetCursorPosition() return 960, 540 end
function GetMouseFocus() return nil end
function GetMouseFoci() return {} end
function InCombatLockdown() return WOW.combat end
function UnitAffectingCombat() return WOW.combat end
function IsAltKeyDown() return false end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsModifierKeyDown() return false end
function IsLoggedIn() return WOW.loggedIn or false end
function UnitName(u) return u == "player" and "Tester" or "Someone" end
function UnitFullName(u) return "Tester", "Realm" end
function GetRealmName() return "Realm" end
function GetNormalizedRealmName() return "Realm" end
function UnitClass(u) return "Warrior", "WARRIOR", 1 end
function UnitClassBase(u) return "WARRIOR", 1 end
function UnitRace() return "Human", "Human" end
function UnitSex() return 2 end
function UnitFactionGroup() return "Alliance", "Alliance" end
function UnitLevel(u) return WOW.level or 42 end
function UnitEffectiveLevel(u) return WOW.level or 42 end
function UnitXP() return WOW.xp or 12000 end
function UnitXPMax() return WOW.xpMax or 40000 end
function GetXPExhaustion() return WOW.rested or 5000 end
function IsXPUserDisabled() return false end
function IsResting() return true end
function GetRestState() return 1, "Rested", 2 end
function UnitGUID(u) return "Player-1-000000" .. (u or "player") end
function UnitExists(u) return u == "player" end
function UnitIsUnit(a, b) return a == b end
function UnitIsPlayer() return true end
function UnitIsDead() return false end
function UnitIsGhost() return false end
function UnitIsDeadOrGhost() return false end
function UnitHealth() return 1000 end
function UnitHealthMax() return 1000 end
function UnitPower() return 100 end
function UnitPowerMax() return 100 end
function UnitOnTaxi() return false end
function UnitInParty() return false end
function UnitInRaid() return false end
function UnitIsGroupLeader() return false end
function UnitGroupRolesAssigned() return "NONE" end
function UnitBuff() return nil end
function UnitDebuff() return nil end
function UnitAura() return nil end
function UnitCastingInfo() return nil end
function UnitChannelInfo() return nil end
function UnitPVPName() return "Tester" end
function UnitIsAFK() return false end
function UnitIsDND() return false end
function UnitIsFriend() return true end
function UnitIsEnemy() return false end
function UnitCanAttack() return false end
function UnitReaction() return 5 end
function UnitClassification() return "normal" end
function UnitCreatureType() return "Humanoid" end
function UnitIsVisible() return true end
function UnitIsConnected() return true end
function GetMoney() return WOW.money or 123456 end
function GetNumGroupMembers() return WOW.groupSize or 0 end
function GetNumSubgroupMembers() return 0 end
function IsInGroup() return (WOW.groupSize or 0) > 0 end
function IsInRaid() return false end
function IsInGuild() return false end
function IsInInstance() return WOW.inInstance or false, WOW.instanceType or "none" end
function GetInstanceInfo() return "Azeroth", "none", 0, "", 5, 0, false, 0, 0 end
function GetRealZoneText() return "Elwynn Forest" end
function GetZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "Goldshire" end
function GetMinimapZoneText() return "Goldshire" end
function GetZonePVPInfo() return "friendly" end
function GetNumFactions() return 2 end
function GetFactionInfo(i) return "Stormwind", "desc", 5, 3000, 6000, 4500, false, false, false, false, true, false, false, 72 end
function GetFactionInfoByID(id) return GetFactionInfo(1) end
function GetWatchedFactionInfo() return "Stormwind", 5, 3000, 6000, 4500, 72 end
function SetWatchedFactionIndex() end
function GetFriendshipReputation() return nil end
function GetNumQuestLogEntries() return 0, 0 end
function GetQuestLogTitle() return nil end
function GetQuestLogRewardXP() return 0 end
function GetQuestLogSelection() return 0 end
function SelectQuestLogEntry() end
function GetTitleText() return "" end
function GetRewardXP() return 0 end
function GetQuestID() return 0 end
function IsQuestComplete() return false end
function GetNumLootItems() return 0 end
function GetLootRollItemInfo() return nil end
function GetLootRollItemLink() return nil end
function GetLootRollTimeLeft() return 0 end
function RollOnLoot() WOW.rolled = (WOW.rolled or 0) + 1 end
function ConfirmLootRoll() end
function GetItemInfo(id) return "Sample Item", "|cffffffff|Hitem:1::::::::1:::::|h[Sample Item]|h|r", 1, 10, 1, "Armor", "Cloth", 1, "INVTYPE_CHEST", 134400, 10 end
function GetItemInfoInstant(id) return 1, "Armor", "Cloth", "INVTYPE_CHEST", 134400, 4, 1 end
function GetItemQualityColor(q) return 1, 1, 1, "ffffffff" end
function GetItemCount() return 0 end
function GetItemIcon() return 134400 end
function GetInventoryItemLink() return nil end
function GetInventoryItemID() return nil end
function GetInventoryItemDurability() return 100, 100 end
function GetInventoryItemTexture() return 134400 end
function GetInventorySlotInfo(slot) return 1, 134400 end
function GetAverageItemLevel() return 200, 200, 200 end
function GetDetailedItemLevelInfo() return 200, false, 200 end
function GetContainerNumSlots() return 0 end
function GetContainerItemInfo() return nil end
function GetContainerItemLink() return nil end
function GetContainerNumFreeSlots() return 10, 0 end
function GetSpellInfo(id) return "Sample Spell", nil, 136243, 1500, 0, 30, id end
function GetSpellTexture() return 136243 end
function GetSpellCooldown() return 0, 0, 1 end
function IsSpellKnown() return false end
function IsPlayerSpell() return false end
function GetSpellBookItemInfo() return nil end
function GetTalentInfo() return nil end
function GetNumTalentTabs() return 3 end
function GetNumTalents() return 0 end
function GetUnspentTalentPoints() return 0 end
function GetSpecialization() return 1 end
function GetSpecializationInfo() return 71, "Arms", "", 132355, "DAMAGER" end
function GetNumSpecializations() return 3 end
function GetActiveSpecGroup() return 1 end
function HasSoulstone() return nil end
function UseSoulstone() end
function RepopMe() WOW.repop = true end
function RetrieveCorpse() end
function AcceptResurrect() end
function DeclineResurrect() end
function AcceptGroup() WOW.accepted = true end
function DeclineGroup() WOW.declined = true end
function ConfirmReadyCheck(v) WOW.readyAnswer = v end
function DoReadyCheck() end
function AcceptQuest() end
function LeaveParty() end
function ConfirmSummon() end
function CancelSummon() end
function GetSummonConfirmSummoner() return nil end
function GetSummonConfirmAreaName() return nil end
function GetSummonConfirmTimeLeft() return 0 end
function AcceptDuel() end
function CancelDuel() end
function AcceptBattlefieldPort() end
function GetBattlefieldStatus() return "none" end
function GetMaxBattlefieldID() return 0 end
function GetBattlefieldPortExpiration() return 0 end
function GetLFGProposal() return false end
function GetLFGDungeonInfo() return nil end
function AcceptProposal() end
function RejectProposal() end
function GetLFGQueueStats() return false end
function GetLFGMode() return nil end
function IsInLFGDungeon() return false end
function GetLFGRoleUpdate() return false end
function GetGuildInfo() return nil end
function GetNumGuildMembers() return 0 end
function GetGuildRosterInfo() return nil end
function GetNumFriends() return 0 end
function GetFriendInfo() return nil end
function BNGetNumFriends() return 0, 0 end
function BNGetFriendInfo() return nil end
function IsFalling() return false end
function IsFlying() return false end
function IsMounted() return false end
function IsSwimming() return false end
function IsStealthed() return false end
function GetUnitSpeed() return 0 end
function GetPlayerFacing() return 0 end
function GetPlayerMapPosition() return 0.5, 0.5 end
function GetCurrentMapAreaID() return 1 end
function SetMapToCurrentZone() end
function GetBindingKey(action) return WOW.bindings and WOW.bindings[action] or nil end
function GetBindingAction() return "" end
function GetBindingText(k) return k end
function SetBinding() return true end
function SetOverrideBindingClick(owner, prio, key, name) WOW.overrides = WOW.overrides or {} WOW.overrides[key] = name end
function SetOverrideBinding() end
function ClearOverrideBindings(owner) WOW.overrides = {} end
function SaveBindings() end
function GetCurrentBindingSet() return 1 end
function GetNumBindings() return 0 end
function GetBinding(i) return nil end
function RegisterStateDriver() end
function UnregisterStateDriver() end
function SecureHandlerSetFrameRef() end
function SecureHandlerExecute() end
function SecureHandlerWrapScript() end
function ReloadUI() WOW.reloaded = true end
C_UI = { Reload = ReloadUI, GetAspectRatio = function() return 1.78 end }
function Logout() end
function IsAddOnLoaded(name) return (WOW.addons[name] and WOW.addons[name].loaded) or false end
function GetAddOnMetadata(name, field) local a = WOW.addons[name] return a and a.meta and a.meta[field] or nil end
function GetAddOnInfo(name) local a = WOW.addons[name] if not a then return nil end return name, name, "", a.enabled ~= 0, "INSECURE", "" end
function GetAddOnEnableState(character, name) local a = WOW.addons[name] return a and a.enabled or 0 end
function GetNumAddOns() local n = 0 for _ in pairs(WOW.addons) do n = n + 1 end return n end
function LoadAddOn(name) return false, "DISABLED" end
function EnableAddOn() end
function DisableAddOn() end
function GetAddOnDependencies() return nil end
function GetAddOnOptionalDependencies() return nil end
C_AddOns = {
    DoesAddOnExist = function(name) return WOW.addons[name] ~= nil end,
    GetAddOnEnableState = function(name, character) local a = WOW.addons[name] return a and a.enabled or 0 end,
    IsAddOnLoaded = IsAddOnLoaded,
    GetAddOnMetadata = GetAddOnMetadata,
    GetAddOnInfo = GetAddOnInfo,
    GetNumAddOns = GetNumAddOns,
    LoadAddOn = LoadAddOn,
    EnableAddOn = EnableAddOn,
    DisableAddOn = DisableAddOn,
    GetAddOnDependencies = GetAddOnDependencies,
    GetAddOnOptionalDependencies = GetAddOnOptionalDependencies,
}
Enum = setmetatable({}, { __index = function(t, k)
    local e = setmetatable({}, { __index = function(_, k2) return 0 end })
    rawset(t, k, e)
    return e
end })
Enum.AddOnEnableState = { None = 0, Some = 1, All = 2 }
C_Timer = {}
function C_Timer.After(delay, fn) WOW.timers[#WOW.timers + 1] = { at = WOW.clock + delay, fn = fn } end
function C_Timer.NewTimer(delay, fn)
    local t = { at = WOW.clock + delay, fn = fn, cancelled = false }
    function t:Cancel() self.cancelled = true end
    function t:IsCancelled() return self.cancelled end
    WOW.timers[#WOW.timers + 1] = t
    return t
end
function C_Timer.NewTicker(delay, fn, n)
    local t = { at = WOW.clock + delay, fn = fn, cancelled = false, every = delay, left = n }
    function t:Cancel() self.cancelled = true end
    function t:IsCancelled() return self.cancelled end
    WOW.timers[#WOW.timers + 1] = t
    return t
end
-- unknown C_ namespaces: tables of do-nothing functions
setmetatable(_G, { __index = function(t, k)
    if type(k) == "string" and k:match("^C_%u") then
        local ns = setmetatable({}, { __index = function(_, fn) return function() return nil end end })
        rawset(t, k, ns)
        return ns
    end
    return nil
end })
-- namespaces the addon reads at load or login with specific shapes
C_Map = { GetBestMapForUnit = function() return 37 end, GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
    GetMapInfo = function(id) return { mapID = id, name = "Elwynn Forest", mapType = 3, parentMapID = 13 } end,
    GetMapChildrenInfo = function() return {} end, GetUserWaypoint = function() return nil end, HasUserWaypoint = function() return false end,
    CanSetUserWaypointOnMap = function() return false end, SetUserWaypoint = function() end, ClearUserWaypoint = function() end,
    GetWorldPosFromMapPos = function() return 1, { x = 0, y = 0 } end, GetMapWorldSize = function() return 1000, 1000 end }
C_QuestLog = { GetNumQuestLogEntries = function() return 0, 0 end, GetInfo = function() return nil end, GetQuestLogRewardXP = function() return 0 end,
    IsComplete = function() return false end, GetTitleForQuestID = function() return nil end, GetQuestWatchType = function() return nil end,
    GetSelectedQuest = function() return 0 end, SetSelectedQuest = function() end, GetMaxNumQuestsCanAccept = function() return 25 end,
    GetNumQuestWatches = function() return 0 end, IsOnQuest = function() return false end, GetQuestsOnMap = function() return {} end }
C_Reputation = { GetWatchedFactionData = function() return { name = "Stormwind", reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 6000, currentStanding = 4500, factionID = 72 } end,
    GetFactionDataByID = function() return nil end, GetNumFactions = function() return 2 end, GetFactionDataByIndex = function() return nil end,
    IsFactionParagon = function() return false end, GetFactionParagonInfo = function() return nil end, IsMajorFaction = function() return false end,
    SetWatchedFactionByIndex = function() end, GetFactionParagonInfo = function() return nil end }
C_CurrencyInfo = { GetCurrencyInfo = function() return nil end, GetCurrencyListSize = function() return 0 end }
C_Item = { GetItemInfo = GetItemInfo, GetItemInfoInstant = GetItemInfoInstant, GetItemQualityColor = function(q) return CreateColor(1, 1, 1, 1) end,
    GetItemIconByID = function() return 134400 end, GetItemNameByID = function() return "Sample Item" end, IsItemDataCachedByID = function() return true end,
    RequestLoadItemDataByID = function() end, GetDetailedItemLevelInfo = GetDetailedItemLevelInfo, GetItemCount = GetItemCount,
    GetCurrentItemLevel = function() return 200 end, DoesItemExist = function() return false end, GetItemLink = function() return nil end,
    GetItemInventoryTypeByID = function() return 5 end, GetItemClassInfo = function() return "Armor" end, GetItemSubClassInfo = function() return "Cloth" end }
C_Spell = { GetSpellInfo = function(id) return { name = "Sample Spell", iconID = 136243, spellID = id, castTime = 0 } end, GetSpellTexture = function() return 136243 end,
    GetSpellName = function() return "Sample Spell" end, GetSpellCooldown = function() return { startTime = 0, duration = 0, isEnabled = true } end, DoesSpellExist = function() return true end }
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemInfo = function() return nil end, GetContainerItemLink = function() return nil end,
    GetContainerNumFreeSlots = function() return 10, 0 end, GetContainerItemID = function() return nil end }
C_UnitAuras = { GetAuraDataByIndex = function() return nil end, GetBuffDataByIndex = function() return nil end, GetPlayerAuraBySpellID = function() return nil end,
    GetAuraDataBySlot = function() return nil end, GetAuraSlots = function() return nil end }
C_PlayerInfo = { GetPlayerMythicPlusRatingSummary = function() return nil end, IsPlayerInGuildFromGUID = function() return false end,
    UnitIsSameServer = function() return true end, GetClass = function() return { classID = 1, classFile = "WARRIOR" } end }
C_PvP = { IsPVPMap = function() return false end, IsBattleground = function() return false end, IsArena = function() return false end, IsWarModeDesired = function() return false end,
    GetActiveMatchState = function() return 0 end, IsInBrawl = function() return false end, IsRatedMap = function() return false end }
C_LFGInfo = { GetDungeonInfo = function() return nil end, GetLFDLockStates = function() return {} end }
C_LFGList = { GetActiveEntryInfo = function() return nil end, HasActiveEntryInfo = function() return false end, GetApplications = function() return {} end }
C_ChallengeMode = { GetActiveKeystoneInfo = function() return nil end, IsChallengeModeActive = function() return false end, GetMapUIInfo = function() return "Dungeon", 1, 1800 end,
    GetActiveChallengeMapID = function() return nil end, GetCompletionInfo = function() return nil end, GetOverallDungeonScore = function() return 0 end, GetDeathCount = function() return 0, 0 end,
    GetChallengeCompletionInfo = function() return nil end, GetSlottedKeystoneInfo = function() return nil end, GetPowerLevelDamageHealthModifier = function() return 0 end,
    GetAffixInfo = function() return "Affix", "", 1 end }
C_MythicPlus = { GetOwnedKeystoneLevel = function() return nil end, GetOwnedKeystoneChallengeMapID = function() return nil end, GetCurrentAffixes = function() return nil end,
    GetRunHistory = function() return {} end, RequestMapInfo = function() end, GetCurrentSeason = function() return 1 end, GetWeeklyChestRewardLevel = function() return 0 end,
    IsWeeklyRewardAvailable = function() return false end, GetOwnedKeystoneMapID = function() return nil end, GetSeasonBestForMap = function() return nil end }
C_WeeklyRewards = { HasAvailableRewards = function() return false end, CanClaimRewards = function() return false end, GetActivities = function() return {} end,
    GetConquestWeeklyProgress = function() return nil end, AreRewardsForCurrentRewardPeriod = function() return true end, HasGeneratedRewards = function() return false end }
C_DelvesUI = { GetCurrentDelvesSeasonNumber = function() return 1 end, HasActiveDelve = function() return false end, GetDelvesAffixSpellsForSeason = function() return {} end,
    GetFactionForCompanion = function() return 0 end, GetCreatureDisplayInfoForCompanion = function() return nil end, GetCompanionTraitsForDelve = function() return {} end }
C_PartyInfo = { GetInviteConfirmationInvalidQueues = function() return {} end, GetInviteReferralInfo = function() return nil end, ConfirmInviteUnit = function() end,
    InviteUnit = function() end, LeaveParty = function() end, IsPartyFull = function() return false end, GetActiveCategories = function() return {} end,
    GetInviteConfirmationInfo = function() return nil end, ConfirmInviteTravelPass = function() end, ConfirmRequestInviteFromUnit = function() end }
C_ClassTalents = { GetActiveConfigID = function() return nil end, GetConfigIDsBySpecID = function() return {} end, GetLastSelectedSavedConfigID = function() return nil end,
    GetStarterBuildActive = function() return false end, GetHasStarterBuild = function() return false end }
C_Traits = { GetConfigInfo = function() return nil end, GetTreeNodes = function() return {} end, GetNodeInfo = function() return nil end, GetTreeCurrencyInfo = function() return {} end }
C_SpecializationInfo = { GetSpecialization = function() return 1 end, GetSpecializationInfo = GetSpecializationInfo, CanPlayerUseTalentSpecUI = function() return true end }
C_TalkingHead = { IsCurrentlyPlaying = function() return false end, GetCurrentLineInfo = function() return nil end, IgnoreCurrentTalkingHead = function() end }
C_EventUtils = { IsEventValid = function() return true end }
C_Housing = { IsInsideHouse = function() return false end }
C_CVar = { GetCVar = GetCVar, SetCVar = SetCVar, GetCVarBool = GetCVarBool, GetCVarDefault = function() return "0" end, RegisterCVar = function() end }
C_SuperTrack = { IsSuperTrackingAnything = function() return false end, GetSuperTrackedQuestID = function() return 0 end, SetSuperTrackedUserWaypoint = function() end,
    IsSuperTrackingUserWaypoint = function() return false end, GetSuperTrackedMapPin = function() return nil end, ClearAllSuperTracked = function() end }
C_Navigation = { GetDistance = function() return 0 end, GetFrame = function() return nil end, WasClampedToScreen = function() return false end, HasValidScreenPosition = function() return false end,
    GetTargetState = function() return 0 end }
C_GossipInfo = { GetOptions = function() return {} end, GetNumOptions = function() return 0 end, SelectOption = function() end, GetText = function() return "" end,
    GetActiveQuests = function() return {} end, GetAvailableQuests = function() return {} end, CloseGossip = function() end }
C_TaxiMap = { GetAllTaxiNodes = function() return {} end, GetTaxiNodesForMap = function() return {} end }
C_Calendar = { GetDate = function() return { year = 2026, month = 11, monthDay = 6, weekday = 6, hour = 12, minute = 0 } end }
C_DateAndTime = { GetCurrentCalendarTime = function() return { year = 2026, month = 11, monthDay = 6, weekday = 6, hour = 12, minute = 0 } end,
    GetServerTimeLocal = function() return GetServerTime() end, GetSecondsUntilDailyReset = function() return 3600 end, GetSecondsUntilWeeklyReset = function() return 36000 end }
C_Scenario = { IsInScenario = function() return false end, GetInfo = function() return nil end, GetStepInfo = function() return nil end }
C_LossOfControl = { GetActiveLossOfControlDataCount = function() return 0 end }
C_FriendList = { GetNumFriends = function() return 0 end, GetFriendInfoByIndex = function() return nil end, GetNumOnlineFriends = function() return 0 end }
C_BattleNet = { GetFriendAccountInfo = function() return nil end, GetFriendNumGameAccounts = function() return 0 end }
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function() end, GetChannelShortcutForChannelID = function() return "" end,
    IsAddonMessagePrefixRegistered = function() return false end }
C_GuildInfo = { GuildRoster = function() end, IsGuildOfficer = function() return false end, GetGuildRankOrder = function() return 1 end }
C_LootHistory = { GetNumItems = function() return 0 end, GetItem = function() return nil end, GetSortedInfoForDrop = function() return nil end, GetAllEncounterInfos = function() return {} end,
    GetSortedDropsForEncounter = function() return {} end, GetInfoForItemSlot = function() return nil end }
C_LootJournal = {}
C_TradeSkillUI = { GetAllRecipeIDs = function() return {} end, GetChildProfessionInfos = function() return {} end, GetProfessionInfoBySkillLineID = function() return nil end,
    GetConcentrationCurrencyID = function() return 0 end, GetBaseProfessionInfo = function() return nil end }
C_Soulbinds = { GetActiveSoulbindID = function() return 0 end }
C_MajorFactions = { GetMajorFactionIDs = function() return {} end, GetMajorFactionData = function() return nil end, GetMajorFactionRenownInfo = function() return nil end,
    HasMaximumRenown = function() return false end, GetCurrentRenownLevel = function() return 0 end, GetRenownLevels = function() return {} end, GetRenownRewardsForLevel = function() return {} end }
C_QuestInfoSystem = { HasQuestRewardCurrencies = function() return false end }
C_TaskQuest = { GetQuestsForPlayerByMapID = function() return {} end, GetQuestTimeLeftMinutes = function() return nil end, IsActive = function() return false end }
C_AreaPoiInfo = { GetAreaPOIForMap = function() return {} end, GetAreaPOIInfo = function() return nil end, GetAreaPOISecondsLeft = function() return 0 end }
C_GameRules = { IsGameRuleActive = function() return false end }
C_Seasons = { HasActiveSeason = function() return false end, GetActiveSeason = function() return 0 end }
C_Engraving = { IsEngravingEnabled = function() return false end }
C_PetJournal = {}
C_MountJournal = { GetNumMounts = function() return 0 end, GetCollectedFilterSetting = function() return true end, GetNumDisplayedMounts = function() return 0 end }
C_ToyBox = { GetNumToys = function() return 0 end, GetNumLearnedDisplayedToys = function() return 0 end }
C_TransmogCollection = { GetAppearanceSources = function() return {} end }
C_Heirloom = { GetNumHeirlooms = function() return 0 end }
C_Garrison = {}
C_CovenantSanctumUI = {}
C_Covenants = {}
C_GenericWidgetDisplay = {}
C_UIWidgetManager = { GetAllWidgetsBySetID = function() return {} end, GetTopCenterWidgetSetID = function() return 0 end }
C_EncounterJournal = { GetEncountersOnMap = function() return {} end }
C_VoiceChat = {}
C_Social = {}
C_StorePublic = { IsEnabled = function() return false end }
C_System = { GetFrameStack = function() return {} end }
C_Loot = { IsLegacyLootModeEnabled = function() return false end }
C_LevelLink = { IsPlayerLevelLinked = function() return false end }
C_XMLUtil = {}
C_SpellBook = { GetSpellBookItemInfo = function() return nil end, GetNumSpellBookSkillLines = function() return 0 end, GetSpellBookSkillLineInfo = function() return nil end,
    IsSpellKnown = function() return false end, GetSpellBookItemName = function() return nil end, IsSpellBookItemPassive = function() return false end }
C_Minimap = { GetViewRadius = function() return 100 end, IsTrackingHiddenQuests = function() return false end, GetNumTrackingTypes = function() return 0 end }
C_Commentator = {}
C_Console = { GetAllCommands = function() return {} end }
C_EditMode = { GetLayouts = function() return { layouts = {} } end, IsEditModeActive = function() return false end }
EditModeManagerFrame = NewObject("Frame", "EditModeManagerFrame", UIParent)
EditModeManagerFrame.IsEditModeActive = function() return false end
Settings = { OpenToCategory = function() end, RegisterCanvasLayoutCategory = function() return { GetID = function() return 1 end } end, RegisterAddOnCategory = function() end,
    RegisterVerticalLayoutCategory = function() return { GetID = function() return 1 end } end }
InterfaceOptions_AddCategory = function() end
InterfaceOptionsFrame_OpenToCategory = function() end
LibStub = nil
function GetBuildInfo()
    if WOW.flavor == "forever" then return "1.60.1", "60001", "Nov 1 2026", 16001, "", "", 16001 end
    return "12.1.5", "61000", "Nov 1 2026", 120105, "", "", 120105
end
WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_BURNING_CRUSADE_CLASSIC, WOW_PROJECT_WRATH_CLASSIC, WOW_PROJECT_CATACLYSM_CLASSIC, WOW_PROJECT_MISTS_CLASSIC = 1, 2, 5, 11, 14, 19
function WOW.SetFlavor(flavor)
    WOW.flavor = flavor
    if flavor == "forever" then
        WOW_PROJECT_ID = WOW_PROJECT_CLASSIC
        Constants = { LegacyConsts = { LEGACY_POINTS_TRAIT_CURRENCY_ID = 3200 } }
        LE_EXPANSION_LEVEL_CURRENT = 0
        MAX_PLAYER_LEVEL = 60
    else
        WOW_PROJECT_ID = WOW_PROJECT_MAINLINE
        Constants = { }
        LE_EXPANSION_LEVEL_CURRENT = 10
        MAX_PLAYER_LEVEL = 80
    end
end
WOW.SetFlavor("retail")
function GetExpansionLevel() return LE_EXPANSION_LEVEL_CURRENT end
function GetAccountExpansionLevel() return LE_EXPANSION_LEVEL_CURRENT end
function GetServerExpansionLevel() return LE_EXPANSION_LEVEL_CURRENT end
function GetClientDisplayExpansionLevel() return LE_EXPANSION_LEVEL_CURRENT end

-- secrets: by default the client hands out nothing secret; a test can make a value secret with WOW.MakeSecret
WOW.secrets = setmetatable({}, { __mode = "k" })
function issecretvalue(v) return type(v) == "table" and WOW.secrets[v] == true or false end
function canaccessvalue(v) return not issecretvalue(v) end
function canaccesstable(t) return not issecretvalue(t) end
function issecrettable(t) return issecretvalue(t) end
function WOW.MakeSecret() local s = setmetatable({}, { __tostring = function() return "<secret>" end }) WOW.secrets[s] = true return s end

-- ---------------------------------------------------------------- frames and events
function CreateFrame(kind, name, parent, template, id)
    local f = NewObject(kind or "Frame", name, parent or nil, template)
    if kind == "GameTooltip" then f.__lines = {} end
    if kind == "Button" or kind == "CheckButton" then f.__enabled = true end
    if template and template:find("Backdrop") then f.SetBackdrop = Methods.SetBackdrop end
    return f
end
BackdropTemplateMixin = { SetBackdrop = Methods.SetBackdrop }
function WOW.Fire(event, ...)
    local n = 0
    for _, f in ipairs(WOW.frames) do
        if f.__events[event] then
            local s = f.__scripts.OnEvent
            if s then s(f, event, ...) n = n + 1 end
        end
    end
    return n
end
-- advance the clock: due timers fire, shown frames with OnUpdate step
function WOW.Step(dt, steps)
    steps = steps or 1
    for _ = 1, steps do
        WOW.clock = WOW.clock + dt
        local due = {}
        for i = #WOW.timers, 1, -1 do
            local t = WOW.timers[i]
            if t.cancelled then table.remove(WOW.timers, i)
            elseif t.at <= WOW.clock then
                due[#due + 1] = t
                if t.every and (t.left == nil or t.left > 1) then
                    t.at = t.at + t.every
                    if t.left then t.left = t.left - 1 end
                else
                    table.remove(WOW.timers, i)
                end
            end
        end
        for i = #due, 1, -1 do local t = due[i] if not t.cancelled then t.fn(t) end end
        for _, f in ipairs(WOW.frames) do
            local s = f.__scripts.OnUpdate
            if s and f:IsVisible() then s(f, dt) end
        end
    end
end
function WOW.Login()
    WOW.loggedIn = true
    WOW.Fire("ADDON_LOADED", "BanzaiSland")
    WOW.Fire("PLAYER_LOGIN")
    WOW.Fire("PLAYER_ENTERING_WORLD", true, false)
    WOW.Fire("LOADING_SCREEN_DISABLED")
    WOW.Step(0.05, 2)
end
function WOW.EnterCombat() WOW.combat = true WOW.Fire("PLAYER_REGEN_DISABLED") end
function WOW.LeaveCombat() WOW.combat = false WOW.Fire("PLAYER_REGEN_ENABLED") end
function WOW.Slash(cmd, msg)
    for key, fn in pairs(SlashCmdList) do
        local i = 1
        while _G["SLASH_" .. key .. i] do
            if _G["SLASH_" .. key .. i] == cmd then fn(msg or "") return true end
            i = i + 1
        end
    end
    return false
end
function WOW.LastPrint() return WOW.prints[#WOW.prints] end
function WOW.PrintsMatching(pattern)
    local out = {}
    for _, p in ipairs(WOW.prints) do if p:find(pattern) then out[#out + 1] = p end end
    return out
end
function WOW.Frame(name) return WOW.named[name] end
return WOW
