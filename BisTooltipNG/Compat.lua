-- BisTooltipNG — Compat.lua
-- Back-ports for the genuine 2.4.3 client (build 8606). The addon is
-- self-contained and needs no compatibility addon:
--   * globals and widget methods the embedded libraries call are defined only
--     when the client lacks them, so a native implementation (or one supplied
--     by another addon) is never replaced;
--   * helpers used only by this addon live in BisTooltipNG_Compat.
-- Loaded first, before LibStub and the Ace3 libraries.

local Compat = {}
BisTooltipNG_Compat = Compat

--------------------------------------------------------------------------------
-- Globals required by the embedded libraries
--------------------------------------------------------------------------------
if not wipe then
    function wipe(t)
        for k in pairs(t) do t[k] = nil end
        return t
    end
end
if not table.wipe then table.wipe = wipe end

if not print then
    function print(...)
        local parts = {}
        for i = 1, select("#", ...) do
            parts[i] = tostring((select(i, ...)))
        end
        DEFAULT_CHAT_FRAME:AddMessage(table.concat(parts, " "))
    end
end

-- Client flavour constants (8.1+). Unset, `WOW_PROJECT_ID == WOW_PROJECT_MAINLINE`
-- is nil == nil -> true and LibDBIcon / AceGUI pick their retail code paths.
if WOW_PROJECT_ID == nil then
    WOW_PROJECT_MAINLINE = WOW_PROJECT_MAINLINE or 1
    WOW_PROJECT_CLASSIC = WOW_PROJECT_CLASSIC or 2
    WOW_PROJECT_BURNING_CRUSADE_CLASSIC = WOW_PROJECT_BURNING_CRUSADE_CLASSIC or 5
    WOW_PROJECT_ID = WOW_PROJECT_BURNING_CRUSADE_CLASSIC
end

-- CallbackHandler-1.0 dispatches every callback through it.
if not securecallfunction then
    function securecallfunction(func, ...)
        return func(...)
    end
end

-- AceDB-3.0 builds its region profile key from these at load time.
if not GetCurrentRegion then
    function GetCurrentRegion() return 1 end
end
if not GetCurrentRegionName then
    function GetCurrentRegionName() return "US" end
end

-- AceGUI widgets play sounds by SOUNDKIT id; 2.4.3 PlaySound takes the name.
SOUNDKIT = SOUNDKIT or {}
do
    local sounds = {
        IG_MAINMENU_OPTION = "igMainMenuOption",
        IG_MAINMENU_OPTION_CHECKBOX_ON = "igMainMenuOptionCheckBoxOn",
        IG_MAINMENU_OPTION_CHECKBOX_OFF = "igMainMenuOptionCheckBoxOff",
        IG_CHARACTER_INFO_TAB = "igCharacterInfoTab",
        GS_TITLE_OPTION_EXIT = "gsTitleOptionExit",
        IG_PLAYER_INVITE_DECLINE = "igPlayerInviteDecline",
    }
    for k, v in pairs(sounds) do
        if SOUNDKIT[k] == nil then SOUNDKIT[k] = v end
    end
end

-- AceConfigDialog:AddToBlizOptions registers panels through the retail
-- Settings API; bridge it onto the 2.4.3 Interface Options panel list.
if not Settings then
    Settings = {}
    local categories = {}
    function Settings.RegisterCanvasLayoutCategory(frame, name)
        frame.name = name
        local cat = { ID = name, name = name, frame = frame }
        categories[name] = cat
        return cat
    end
    function Settings.RegisterCanvasLayoutSubcategory(parent, frame, name)
        frame.name = name
        frame.parent = parent and (parent.name or parent.ID) or nil
        local cat = { ID = name, name = name, frame = frame, parentID = parent and parent.ID }
        categories[name] = cat
        return cat
    end
    function Settings.GetCategory(id)
        return categories[id]
    end
    function Settings.RegisterAddOnCategory(cat)
        if cat and cat.frame then
            InterfaceOptions_AddCategory(cat.frame)
        end
    end
    function Settings.OpenToCategory(id)
        local cat = categories[id]
        InterfaceOptionsFrame_OpenToCategory(cat and cat.frame or id)
    end
end

--------------------------------------------------------------------------------
-- Widget methods added in later clients (injected only where missing)
--------------------------------------------------------------------------------
do
    local function noop() end
    local methods = {
        SetSize = function(self, w, h)
            self:SetWidth(w)
            self:SetHeight(h or w)
        end,
        GetSize = function(self)
            return self:GetWidth(), self:GetHeight()
        end,
        SetShown = function(self, shown)
            if shown then self:Show() else self:Hide() end
        end,
        SetResizeBounds = function(self, minW, minH, maxW, maxH)
            if self.SetMinResize then self:SetMinResize(minW, minH) end
            if maxW and self.SetMaxResize then self:SetMaxResize(maxW, maxH) end
        end,
        SetFixedFrameStrata = noop,
        SetFixedFrameLevel = noop,
        SetMotionScriptsWhileDisabled = noop,
        SetWordWrap = noop,
        SetClipsChildren = noop,
        SetHyperlinksEnabled = noop,
        SetCountInvisibleLetters = noop,
        GetCountInvisibleLetters = function() return 0 end,
        SetNumLines = noop,
        HasFocus = function() return false end,
        EnableGamePadButton = noop,
        SetHighlightTexCoord = noop,
        -- Button font setters were renamed in 3.0 (SetTextFontObject -> SetNormalFontObject)
        SetNormalFontObject = function(self, font)
            if self.SetTextFontObject then self:SetTextFontObject(font) end
        end,
        GetNormalFontObject = function(self)
            return self.GetTextFontObject and self:GetTextFontObject() or nil
        end,
        SetDisabledFontObject = noop,
        -- Animations arrived in 3.1; LibDBIcon builds a fade-out group for its
        -- minimap button. An inert group keeps the button static instead.
        CreateAnimationGroup = function()
            local inert = {}
            setmetatable(inert, { __index = function() return function() return inert end end })
            inert.IsPlaying = function() return false end
            return inert
        end,
    }
    local textureMethods = {
        -- retail solid-colour fill; 2.4.3 SetTexture accepts r, g, b, a
        SetColorTexture = function(self, r, g, b, a)
            self:SetTexture(r, g, b, a)
        end,
    }
    local fontStringMethods = {
        GetStringHeight = function(self) return self:GetHeight() end,
        SetSpacing = noop,
        SetNonSpaceWrap = noop,
    }

    local function inject(object, list)
        local mt = getmetatable(object)
        local index = mt and mt.__index
        if type(index) ~= "table" then return end
        for name, func in pairs(list) do
            if not object[name] then index[name] = func end
        end
    end

    local probe = CreateFrame("Frame")
    probe:Hide()
    local texture = probe:CreateTexture()
    local fontString = probe:CreateFontString()
    inject(texture, methods)
    inject(texture, textureMethods)
    inject(fontString, methods)
    inject(fontString, fontStringMethods)

    local done = {}
    local function injectFrame(frame)
        local kind = frame:GetObjectType()
        if done[kind] then return end
        done[kind] = true
        inject(frame, methods)
    end
    injectFrame(probe)
    for _, kind in ipairs({ "Button", "CheckButton", "ScrollFrame", "Slider", "StatusBar" }) do
        local f = CreateFrame(kind)
        f:Hide()
        injectFrame(f)
    end
    -- A bare EditBox auto-focuses and would swallow keyboard input; release it.
    local edit = CreateFrame("EditBox")
    edit:SetAutoFocus(false)
    edit:ClearFocus()
    edit:Hide()
    injectFrame(edit)
    injectFrame(GameTooltip)
    local f = EnumerateFrames()
    while f do
        injectFrame(f)
        f = EnumerateFrames(f)
    end
end

--------------------------------------------------------------------------------
-- Addon helpers
--------------------------------------------------------------------------------

-- C_Timer.After replacement.
do
    local timers = {}
    local runner = CreateFrame("Frame")
    runner:Hide()
    runner:SetScript("OnUpdate", function(self)
        local now = GetTime()
        local due
        for i = #timers, 1, -1 do
            local t = timers[i]
            if now >= t.at then
                table.remove(timers, i)
                due = due or {}
                due[#due + 1] = t.fn
            end
        end
        if #timers == 0 then self:Hide() end
        if due then
            for i = #due, 1, -1 do
                local ok, err = pcall(due[i])
                if not ok then geterrorhandler()(err) end
            end
        end
    end)

    function Compat.After(delay, fn)
        timers[#timers + 1] = { at = GetTime() + (delay or 0), fn = fn }
        runner:Show()
    end
end

function Compat.IsInRaid()
    return GetNumRaidMembers() > 0
end

function Compat.IsInGroup()
    return GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0
end

-- GetInventoryItemID (3.0+): parse the id out of the inventory link.
function Compat.GetInventoryItemID(unit, slot)
    local link = GetInventoryItemLink(unit, slot)
    return link and tonumber(link:match("item:(%d+)")) or nil
end

-- Item info loading. 2.4.3 has no GET_ITEM_INFO_RECEIVED: an uncached item is
-- requested from the server through a hidden tooltip and polled until
-- GetItemInfo answers, then every callback waiting on it runs once.
do
    local scanTip = CreateFrame("GameTooltip", "BisTooltipNGScanTooltip", UIParent, "GameTooltipTemplate")
    scanTip:SetOwner(UIParent, "ANCHOR_NONE")

    local waiting = {}   -- itemId -> { callbacks }
    local tries = {}     -- itemId -> polls left
    local MAX_POLLS = 40 -- ~12 s at 0.3 s
    local poller = CreateFrame("Frame")
    poller:Hide()
    local nextPoll = 0
    poller:SetScript("OnUpdate", function(self)
        local now = GetTime()
        if now < nextPoll then return end
        nextPoll = now + 0.3
        local ready
        for id in pairs(waiting) do
            if GetItemInfo(id) then
                ready = ready or {}
                ready[#ready + 1] = id
            else
                tries[id] = tries[id] - 1
                if tries[id] <= 0 then
                    waiting[id] = nil
                    tries[id] = nil
                end
            end
        end
        if ready then
            for _, id in ipairs(ready) do
                local callbacks = waiting[id]
                waiting[id] = nil
                tries[id] = nil
                for _, fn in ipairs(callbacks) do
                    local ok, err = pcall(fn, id)
                    if not ok then geterrorhandler()(err) end
                end
            end
        end
        if not next(waiting) then self:Hide() end
    end)

    -- Runs fn(itemId) as soon as GetItemInfo(itemId) has data. Returns true
    -- when the data is already cached (fn is not called in that case).
    function Compat.OnItemInfo(itemId, fn)
        if GetItemInfo(itemId) then return true end
        if not waiting[itemId] then
            waiting[itemId] = {}
            tries[itemId] = MAX_POLLS
            pcall(scanTip.SetHyperlink, scanTip, "item:" .. itemId .. ":0:0:0:0:0:0:0")
        end
        table.insert(waiting[itemId], fn)
        poller:Show()
        return false
    end
end

-- Weapon subclass id (classID 2 numbering) of an item link; nil when the item
-- is not a weapon or not cached. 2.4.3 GetItemInfo only returns the localized
-- type/subtype names, so they are matched against the English client strings.
do
    local WEAPON_SUBCLASS = {
        ["One-Handed Axes"] = 0, ["Two-Handed Axes"] = 1, ["Bows"] = 2, ["Guns"] = 3,
        ["One-Handed Maces"] = 4, ["Two-Handed Maces"] = 5, ["Polearms"] = 6,
        ["One-Handed Swords"] = 7, ["Two-Handed Swords"] = 8, ["Staves"] = 10,
        ["Fist Weapons"] = 13, ["Miscellaneous"] = 14, ["Daggers"] = 15, ["Thrown"] = 16,
        ["Crossbows"] = 18, ["Wands"] = 19, ["Fishing Poles"] = 20, ["Fishing Pole"] = 20,
    }
    function Compat.GetWeaponSubClass(link)
        if not link then return nil end
        local _, _, _, _, _, itemType, subType = GetItemInfo(link)
        if itemType ~= "Weapon" then return nil end
        return WEAPON_SUBCLASS[subType]
    end
end

-- HookScript that also works when the frame has no handler yet: on 2.4.3
-- HookScript does not attach in that case, so the handler is set instead.
function Compat.HookScript(frame, script, fn)
    if frame:GetScript(script) then
        frame:HookScript(script, fn)
    else
        frame:SetScript(script, fn)
    end
end

-- Points spent in a talent tree. 2.4.3 returns them as the 3rd value of
-- GetTalentTabInfo(tab, inspect); summing GetTalentInfo ranks is the fallback.
function Compat.GetTalentTabPoints(tab, inspect)
    local _, _, points = GetTalentTabInfo(tab, inspect)
    if type(points) == "number" then return points end
    points = 0
    for i = 1, GetNumTalents(tab, inspect) or 0 do
        local _, _, _, _, rank = GetTalentInfo(tab, i, inspect)
        points = points + (rank or 0)
    end
    return points
end

-- Icon path of a spell id (generated table, SpellIcons.lua).
function Compat.GetSpellIcon(spellId)
    return spellId and BisTooltipNG_SpellIcons and BisTooltipNG_SpellIcons[spellId] or nil
end

-- ESC closes the frame: 2.4.3 has no SetPropagateKeyboardInput, so a keyboard
-- enabled frame would swallow every key. Named frames go to UISpecialFrames.
function Compat.CloseOnEscape(frame)
    local name = frame:GetName()
    if not name then return end
    for _, n in ipairs(UISpecialFrames) do
        if n == name then return end
    end
    table.insert(UISpecialFrames, name)
end

-- Standard dark panel used by every window of the addon.
function Compat.SetPanelBackdrop(frame)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 16,
        insets = { top = 4, left = 4, bottom = 4, right = 4 },
    })
    frame:SetBackdropColor(0.05, 0.05, 0.10, 0.95)
    frame:SetBackdropBorderColor(1, 0.84, 0, 0.8)
end

-- BasicFrameTemplateWithInset (4.0+) stand-in: a named, movable dialog with
-- .TitleText and .CloseButton, closed by ESC.
function Compat.CreateBasicFrame(name, parent)
    local f = CreateFrame("Frame", name, parent or UIParent)
    Compat.SetPanelBackdrop(f)
    f.TitleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.TitleText:SetPoint("TOP", 0, -9)
    f.CloseButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.CloseButton:SetPoint("TOPRIGHT", 2, 2)
    Compat.CloseOnEscape(f)
    return f
end
