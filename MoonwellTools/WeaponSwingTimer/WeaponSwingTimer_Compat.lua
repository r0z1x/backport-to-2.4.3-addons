--[[-----------------------------------------------------------------------------
WeaponSwingTimer_Compat.lua

Compatibility shim so this TBC-Classic-era addon runs on the Moonwell 2.4.3
client. Loaded FIRST (before every other file) so the polyfills exist by the
time the modules build their frames.

Only widget methods / globals that may be absent on 2.4.3 are polyfilled, and
each is guarded with an existence check, so on a more fully back-ported client
the native implementation is left untouched. Frame templates that simply don't
exist (BackdropTemplate) and the JumpOrAscendStart hook are handled directly in
the module files instead -- a missing template name can't be polyfilled.
-------------------------------------------------------------------------------]]

-- Grab the widget method tables from throwaway objects.
local frame = CreateFrame("Frame")
local Frame_mt = getmetatable(frame).__index
local Texture_mt = getmetatable(frame:CreateTexture()).__index
local slider = CreateFrame("Slider")
local Slider_mt = getmetatable(slider).__index

-- Region:SetSize(w, h) -> SetWidth / SetHeight (added in 3.0).
local function add_setsize(mt)
    if mt and not rawget(mt, "SetSize") then
        mt.SetSize = function(self, w, h)
            self:SetWidth(w)
            self:SetHeight(h or w)
        end
    end
end
add_setsize(Frame_mt)
add_setsize(Texture_mt)

-- Texture:SetColorTexture(r, g, b, a) -> the old SetTexture(r, g, b, a) (4.x).
if Texture_mt and not rawget(Texture_mt, "SetColorTexture") then
    Texture_mt.SetColorTexture = function(self, r, g, b, a)
        self:SetTexture(r, g, b, a)
    end
end

-- Slider:SetObeyStepOnDrag(bool) -> no-op (added in 4.0); stepping still works.
if Slider_mt and not rawget(Slider_mt, "SetObeyStepOnDrag") then
    Slider_mt.SetObeyStepOnDrag = function() end
end

-- GetUnitSpeed(unit) (hunter feign-death move check). If absent, report
-- "not moving" -- the worst case is a feign-death reset isn't auto-cleared.
if not GetUnitSpeed then
    GetUnitSpeed = function() return 0 end
end

-- GetInventoryItemID(unit, slot) was added in 3.0; on 2.4.3 derive the item id
-- from the item link (which 2.4.3 does provide). Called at file scope in the
-- player/target modules, so a nil here aborts their load entirely.
if not GetInventoryItemID then
    GetInventoryItemID = function(unit, slot)
        local link = GetInventoryItemLink(unit, slot)
        if not link then return nil end
        local id = string.match(link, "item:(%d+)")
        return id and tonumber(id) or nil
    end
end

-- InterfaceOptions_AddCategory / InterfaceOptionsFrame_OpenToCategory are the
-- 3.0 Interface Options (ESC menu -> AddOns) system, which does not exist on
-- 2.4.3. Provide a small standalone window that hosts the addon's own config
-- panels with a left-hand category list, so /wst still opens the settings.
-- Install our pair whenever EITHER half is missing (this client has a partial
-- back-port: AddCategory exists but OpenToCategory does not), so the registration
-- and the opener always belong to the same implementation.
if not (InterfaceOptions_AddCategory and InterfaceOptionsFrame_OpenToCategory) then
    -- Keep the originals: our standalone window must only host WeaponSwingTimer's
    -- own panel. Every OTHER addon that registers a category (Recount, Moonwell
    -- Threat Meter, ...) is passed straight through to the original function, so
    -- they no longer leak into the /wst window.
    local orig_AddCategory    = InterfaceOptions_AddCategory
    local orig_OpenToCategory = InterfaceOptionsFrame_OpenToCategory
    local function is_wst(frame)
        -- Every WeaponSwingTimer panel (top + Melee/Hunter sub-categories) is
        -- tagged wst_owned in Config.lua; only those go into our /wst window.
        return frame and frame.wst_owned == true
    end
    local host
    local categories = {}

    local function Select(sel)
        for i, cat in ipairs(categories) do
            if i == sel then cat.frame:Show() else cat.frame:Hide() end
            if cat.button then
                cat.button:SetButtonState(i == sel and "PUSHED" or "NORMAL")
            end
        end
    end

    local function EnsureHost()
        if host then return end
        host = CreateFrame("Frame", "WeaponSwingTimerOptionsHost", UIParent)
        host:SetWidth(820)
        host:SetHeight(660)
        host:SetPoint("CENTER")
        host:SetFrameStrata("DIALOG")
        host:SetToplevel(true)
        host:EnableMouse(true)
        host:SetMovable(true)
        host:RegisterForDrag("LeftButton")
        host:SetScript("OnDragStart", host.StartMoving)
        host:SetScript("OnDragStop", host.StopMovingOrSizing)
        host:SetBackdrop({
            bgFile = "Interface/DialogFrame/UI-DialogBox-Background",
            edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 } })

        local title = host:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -16)
        title:SetText("WeaponSwingTimer")

        local close = CreateFrame("Button", nil, host, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -8, -8)

        host.content = CreateFrame("Frame", nil, host)
        host.content:SetPoint("TOPLEFT", 170, -50)
        host.content:SetPoint("BOTTOMRIGHT", -20, 20)
        host:Hide()
    end

    InterfaceOptions_AddCategory = function(frame)
        -- Only capture WeaponSwingTimer's own panel; delegate the rest.
        if not is_wst(frame) then
            if orig_AddCategory then return orig_AddCategory(frame) end
            return
        end
        EnsureHost()
        local idx = #categories + 1
        categories[idx] = { frame = frame, name = frame.name or ("Page " .. idx) }
        frame:SetParent(host.content)
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", host.content, "TOPLEFT", 0, 0)
        frame:Hide()
        if frame.logo then frame.logo:Hide() end   -- the 1024px landing image would cover everything

        local btn = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
        btn:SetWidth(140)
        btn:SetHeight(22)
        btn:SetPoint("TOPLEFT", 16, -50 - (idx - 1) * 26)
        btn:SetText(categories[idx].name)
        btn:SetScript("OnClick", function() Select(idx) end)
        categories[idx].button = btn

        if idx == 1 then Select(1) end
    end

    InterfaceOptionsFrame_OpenToCategory = function(arg)
        -- Only open our window for WeaponSwingTimer; otherwise defer to the
        -- original opener (if any) and don't hijack other addons.
        local mine = (arg == "WeaponSwingTimer")
        if not mine then
            for _, cat in ipairs(categories) do
                if cat.frame == arg or cat.name == arg then mine = true break end
            end
        end
        if not mine then
            if orig_OpenToCategory then return orig_OpenToCategory(arg) end
            return
        end
        EnsureHost()
        host:Show()
        for i, cat in ipairs(categories) do
            if cat.frame == arg or cat.name == arg then
                Select(i)
                return
            end
        end
        Select(1)
    end
end
