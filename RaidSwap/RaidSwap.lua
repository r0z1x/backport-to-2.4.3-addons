-- Raid Swap
-- Define pairs of raid members; each pair has its own Swap button that swaps
-- just those two between their subgroups. Press it again and they swap back.
--   * Each row is one pair: [ name ] <-> [ name ] [Swap].
--   * "+ Add pair" / "- Remove pair" change how many pairs you have.
-- Pairs are remembered per character. Open with /pswap (or /ps), or click the
-- minimap button. Swapping requires raid leader or assistant.

local ROW_TOP = 32    -- y offset of the first pair row (from frame top)
local ROW_H   = 24    -- height of one pair row
local BOX_W   = 64

local rows = {}       -- rows[i] = { frame, a, b, swap, glow, watch, armed }

-- Set by the Moonwell gate (MoonwellGate.lua, bottom of this file): on any
-- other server the window, the slash command and the minimap button stay off.
local moonwell = false

-- Bloodlust/Heroism alert: after a swap the row remembers the swapped-in player
-- (the 2nd name). When that player casts Bloodlust or Heroism -- caught from the
-- combat log near the bottom of this file -- the row's Swap button pulses gold,
-- so a raid leader can see the lust was popped. Pressing Swap again clears it.
local function AnyGlowing()
    for _, row in ipairs(rows) do
        if row.glowing or (row.a and row.a.glowing) or (row.b and row.b.glowing) then
            return true
        end
    end
    return false
end

local glowPulse = CreateFrame("Frame")
glowPulse:Hide()
glowPulse:SetScript("OnUpdate", function(self, elapsed)
    self.t = (self.t or 0) + elapsed
    local s = math.abs(math.sin(self.t * 2.4))
    local a = 0.4 + 0.45 * s                   -- Swap-button texture alpha
    local bx = 0.5 + 0.5 * s                   -- name-box glow ring alpha
    for _, row in ipairs(rows) do
        if row.glowing and row.glow then row.glow:SetAlpha(a) end
        if row.a and row.a.glowing and row.a.glowFrame then row.a.glowFrame:SetAlpha(bx) end
        if row.b and row.b.glowing and row.b.glowFrame then row.b.glowFrame:SetAlpha(bx) end
    end
end)

local function SetRowGlow(row, on)
    row.glowing = on and true or false
    if row.glow then
        if on then row.glow:Show() else row.glow:Hide(); row.glow:SetAlpha(1) end
    end
    if AnyGlowing() then glowPulse:Show() else glowPulse:Hide() end
end

-- Glow a single name box (gold pulsing border) -- points out exactly who popped
-- Bloodlust/Heroism.
local function SetBoxGlow(box, on)
    box.glowing = on and true or false
    if box.glowFrame then
        if on then box.glowFrame:Show() else box.glowFrame:Hide(); box.glowFrame:SetAlpha(1) end
    end
    if on then
        box:SetBackdropBorderColor(1, 0.82, 0.1, 1)     -- gold edge under the glow
    else
        box:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
    if AnyGlowing() then glowPulse:Show() else glowPulse:Hide() end
end

local PSdebug  = false   -- /ps debug : print Lust casts caught from the combat log
local dumpNext = false   -- /ps dump  : print the next spell event's raw args

-- Normalize a name for comparison: lowercase + drop "-Realm" + trim spaces.
local function NormName(s)
    if not s or s == "" then return nil end
    s = s:lower():gsub("^%s+", ""):gsub("%s+$", "")
    local dash = s:find("-", 1, true)
    if dash then s = s:sub(1, dash - 1) end
    return s ~= "" and s or nil
end

local function CanManage()
    return IsRaidLeader() or IsRaidOfficer()
end

-- Enable/disable a name box. A locked box can't be clicked or typed into and is
-- dimmed, so a filled-in roster isn't changed by accident. Swapping still works
-- while locked -- it only reads the text, it never edits it.
local function SetBoxLocked(box, locked)
    if locked then
        box:ClearFocus()
        box:EnableMouse(false)
        box:EnableKeyboard(false)
        box:SetTextColor(0.6, 0.6, 0.6)
    else
        box:EnableMouse(true)
        box:EnableKeyboard(true)
        box:SetTextColor(1, 1, 1)
    end
end

-- Find a raid roster index by name (exact case-insensitive, else unique prefix).
local function FindRaidIndex(query)
    if not query or query == "" then return nil end
    query = query:lower()

    local prefix, prefixCount
    for i = 1, GetNumRaidMembers() do
        local name = GetRaidRosterInfo(i)
        if name then
            local lname = name:lower()
            if lname == query then
                return i, name
            elseif lname:find(query, 1, true) == 1 then
                prefix = i
                prefixCount = (prefixCount or 0) + 1
            end
        end
    end

    if prefix and prefixCount == 1 then
        return prefix, (GetRaidRosterInfo(prefix))
    end
    return nil, nil, (prefixCount and prefixCount > 1)  -- 3rd return = ambiguous
end

-- Two ways to ask the server to swap two members, both atomic (one roster
-- update, no free slot needed -- so they work even when both groups are full):
--
--  * Out of combat: the native SwapRaidSubgroup(i1, i2), which the server now
--    handles via CMSG_GROUP_SWAP_SUB_GROUP.
--  * In combat: SwapRaidSubgroup()/SetRaidSubgroup() are PROTECTED functions
--    and the client blocks them under combat lockdown, so the packet never
--    leaves. Instead we forward the request over the addon channel (which is
--    not protected) and the server performs the swap. Wire: "MWPS\tNameA\tNameB".
local ADDON_PREFIX = "MWPS"

local function SwapPlayers(ia, ib)
    local nameA, _, sgA = GetRaidRosterInfo(ia)
    local nameB, _, sgB = GetRaidRosterInfo(ib)
    if not sgA or not sgB then return false, "player left the raid" end
    if sgA == sgB then return false, "already in the same group" end

    if InCombatLockdown() then
        SendAddonMessage(ADDON_PREFIX, nameA .. "\t" .. nameB, "RAID")
    else
        SwapRaidSubgroup(ia, ib)
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------

local frame = CreateFrame("Frame", "RaidSwapFrame", UIParent)
frame:Hide()
frame:SetWidth(258)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:SetBackdrop({
    bgFile   = "Interface/DialogFrame/UI-DialogBox-Background",
    edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
})
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if RaidSwapDB then
        local p, _, rp, x, y = self:GetPoint()
        RaidSwapDB.point, RaidSwapDB.relPoint, RaidSwapDB.x, RaidSwapDB.y = p, rp, x, y
    end
end)

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOP", 0, -12)
title:SetText("Raid Swap")

local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)

-- Control buttons (repositioned by Relayout)
local addBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
addBtn:SetWidth(96); addBtn:SetHeight(18); addBtn:SetText("+ Add pair")

local removeBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
removeBtn:SetWidth(96); removeBtn:SetHeight(18); removeBtn:SetText("- Remove pair")

local swapAllBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
swapAllBtn:SetWidth(104); swapAllBtn:SetHeight(22); swapAllBtn:SetText("Swap All")

-- Global lock: while ticked every name box is read-only (see SetBoxLocked).
local lockCheck = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
lockCheck:SetWidth(22); lockCheck:SetHeight(22)
local lockLabel = lockCheck:CreateFontString(nil, "OVERLAY", "GameFontNormal")
lockLabel:SetPoint("LEFT", lockCheck, "RIGHT", 2, 0)
lockLabel:SetText("Lock")

local status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetJustifyH("CENTER")
status:SetHeight(26)

local function SetStatus(msg, isError)
    if not msg or msg == "" then status:SetText(""); return end
    status:SetText((isError and "|cffff5555" or "|cff66ff66") .. msg .. "|r")
end

-- ---------------------------------------------------------------------------
-- Persistence
-- ---------------------------------------------------------------------------

local function SavePairs()
    if not RaidSwapDB then return end
    RaidSwapDB.pairs = {}
    for i, row in ipairs(rows) do
        RaidSwapDB.pairs[i] = { a = row.a:GetText(), b = row.b:GetText() }
    end
end

-- ---------------------------------------------------------------------------
-- Swap one pair
-- ---------------------------------------------------------------------------

local function SwapRow(row)
    if not CanManage() then
        SetStatus("You must be raid leader or assistant.", true)
        return
    end

    local na, nb = row.a:GetText(), row.b:GetText()
    if na == "" or nb == "" then
        SetStatus("Enter both names in this pair.", true)
        return
    end

    local ia, name1, amba = FindRaidIndex(na)
    if not ia then
        SetStatus(amba and ("'" .. na .. "' is ambiguous.") or
                  ("Not found: " .. na), true)
        return
    end

    local ib, name2, ambb = FindRaidIndex(nb)
    if not ib then
        SetStatus(ambb and ("'" .. nb .. "' is ambiguous.") or
                  ("Not found: " .. nb), true)
        return
    end

    if ia == ib then
        SetStatus("That is the same player.", true)
        return
    end

    local ok, err = SwapPlayers(ia, ib)
    if ok then
        SetRowGlow(row, false)            -- clear any prior Lust glow on this row
        SetBoxGlow(row.a, false)
        SetBoxGlow(row.b, false)
        -- arm auto-swap-back: once either of these two pops Lust, swap them back
        row.autoBack = true
        row.pair = { name1, name2 }
        SetStatus("Swapping " .. name1 .. " <-> " .. name2 .. " ...", false)
    else
        SetStatus(err, true)
    end
end

-- Swap every filled pair at once.
local function SwapAll()
    if not CanManage() then
        SetStatus("You must be raid leader or assistant.", true)
        return
    end

    local done, firstError
    for i, row in ipairs(rows) do
        local na, nb = row.a:GetText(), row.b:GetText()
        if na ~= "" or nb ~= "" then
            local ia, ianame, amba = FindRaidIndex(na)
            local ib, ibname, ambb = FindRaidIndex(nb)
            if not ia then
                firstError = firstError or ("row " .. i .. ": '" .. na ..
                    (amba and "' ambiguous" or "' not found"))
            elseif not ib then
                firstError = firstError or ("row " .. i .. ": '" .. nb ..
                    (ambb and "' ambiguous" or "' not found"))
            elseif ia == ib then
                firstError = firstError or ("row " .. i .. ": same player twice")
            else
                local ok, err = SwapPlayers(ia, ib)
                if ok then
                    done = (done or 0) + 1
                    SetRowGlow(row, false)            -- clear any prior Lust glow
                    SetBoxGlow(row.a, false)
                    SetBoxGlow(row.b, false)
                    row.autoBack = true
                    row.pair = { ianame or na, ibname or nb }
                else
                    firstError = firstError or ("row " .. i .. ": " .. err)
                end
            end
        end
    end

    if firstError then
        SetStatus(((done or 0) > 0 and (done .. " swapped, ") or "") .. firstError, true)
    elseif done then
        SetStatus("Swapping " .. done .. " pair" .. (done > 1 and "s" or "") .. " ...", false)
    else
        SetStatus("Fill in at least one pair.", true)
    end
end

-- ---------------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------------

local Relayout  -- forward declaration

-- A plain EditBox with its own backdrop. InputBoxTemplate's tiled middle border
-- renders unreliably here (only the left/right caps show), so we draw a solid
-- rectangle ourselves -- one self-contained field per box, every time.
local BOX_BACKDROP = {
    bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function MakeRowBox(parent)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetAutoFocus(false)
    box:SetWidth(BOX_W)
    box:SetHeight(20)
    box:SetMaxLetters(12)
    box:SetFontObject("ChatFontNormal")
    box:SetTextInsets(5, 5, 0, 0)
    box:SetBackdrop(BOX_BACKDROP)
    box:SetBackdropColor(0.05, 0.05, 0.05, 0.85)
    box:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", SavePairs)

    -- Fat gold glow border, shown when this box's player pops Bloodlust/Heroism.
    -- A frame backdrop hugs the box rectangle exactly (unlike a stretched square
    -- texture, which looked misaligned on a wide box).
    local gf = CreateFrame("Frame", nil, box)
    gf:SetFrameLevel(box:GetFrameLevel() + 1)
    gf:SetPoint("TOPLEFT", box, "TOPLEFT", -3, 3)
    gf:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 3, -3)
    gf:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 })
    gf:SetBackdropBorderColor(1, 0.82, 0.1, 1)
    gf:Hide()
    box.glowFrame = gf

    return box
end

local function CreateRow()
    local row = CreateFrame("Frame", nil, frame)
    row:SetWidth(238)
    row:SetHeight(ROW_H)

    local a = MakeRowBox(row)
    a:SetPoint("LEFT", row, "LEFT", 6, 0)

    local arrow = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    arrow:SetWidth(18)
    arrow:SetJustifyH("CENTER")
    arrow:SetPoint("LEFT", a, "RIGHT", 6, 0)
    arrow:SetText("<->")

    local b = MakeRowBox(row)
    b:SetPoint("LEFT", arrow, "RIGHT", 11, 0)

    local swap = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    swap:SetWidth(48)
    swap:SetHeight(20)
    swap:SetPoint("LEFT", b, "RIGHT", 12, 0)
    swap:SetText("Swap")

    -- Gold pulse overlay, shown when the swapped-in player pops Bloodlust/Heroism.
    local glow = swap:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Buttons\\CheckButtonHilight")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1, 0.82, 0.2)
    glow:SetPoint("TOPLEFT", swap, "TOPLEFT", -5, 5)
    glow:SetPoint("BOTTOMRIGHT", swap, "BOTTOMRIGHT", 5, -5)
    glow:Hide()

    a:SetScript("OnTabPressed", function() b:SetFocus() end)
    b:SetScript("OnTabPressed", function() a:SetFocus() end)

    local rowData = { frame = row, a = a, b = b, swap = swap, glow = glow }
    swap:SetScript("OnClick", function() SwapRow(rowData) end)
    return rowData
end

local function AddRow(textA, textB)
    local row = CreateRow()
    if textA then row.a:SetText(textA) end
    if textB then row.b:SetText(textB) end
    if RaidSwapDB and RaidSwapDB.locked then
        SetBoxLocked(row.a, true)
        SetBoxLocked(row.b, true)
    end
    table.insert(rows, row)
    return row
end

local function RemoveRow()
    local row = table.remove(rows)
    if row then
        row.frame:Hide()
        row.frame:SetParent(nil)
    end
end

function Relayout()
    for i, row in ipairs(rows) do
        row.frame:ClearAllPoints()
        row.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -(ROW_TOP + (i - 1) * ROW_H))
        row.frame:Show()
    end

    local y = ROW_TOP + #rows * ROW_H + 6

    addBtn:ClearAllPoints()
    addBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -y)
    removeBtn:ClearAllPoints()
    removeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -14, -y)
    y = y + 24

    lockCheck:ClearAllPoints()
    lockCheck:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -(y - 2))
    swapAllBtn:ClearAllPoints()
    swapAllBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -14, -y)
    y = y + 26

    status:ClearAllPoints()
    status:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -y)
    status:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -y)
    y = y + 22

    frame:SetHeight(y + 4)

    if #rows > 1 then removeBtn:Enable() else removeBtn:Disable() end
end

addBtn:SetScript("OnClick", function()
    AddRow()
    SavePairs()
    Relayout()
end)
removeBtn:SetScript("OnClick", function()
    if #rows > 1 then
        RemoveRow()
        SavePairs()
        Relayout()
    end
end)
swapAllBtn:SetScript("OnClick", SwapAll)

-- Apply and persist the global lock state across every row.
local function ApplyLock(locked)
    locked = locked and true or false
    for _, row in ipairs(rows) do
        SetBoxLocked(row.a, locked)
        SetBoxLocked(row.b, locked)
    end
    if RaidSwapDB then RaidSwapDB.locked = locked end
end

lockCheck:SetScript("OnClick", function(self)
    ApplyLock(self:GetChecked())
end)

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event)
    if event ~= "PLAYER_LOGIN" then return end
    if not RaidSwapDB then RaidSwapDB = {} end

    if RaidSwapDB.point then
        self:ClearAllPoints()
        self:SetPoint(RaidSwapDB.point, UIParent, RaidSwapDB.relPoint,
                      RaidSwapDB.x, RaidSwapDB.y)
    end

    if RaidSwapDB.pairs and #RaidSwapDB.pairs > 0 then
        for _, p in ipairs(RaidSwapDB.pairs) do
            AddRow(p.a, p.b)
        end
    else
        AddRow(); AddRow()   -- start with two empty pairs
    end
    Relayout()

    lockCheck:SetChecked(RaidSwapDB.locked and true or false)
    ApplyLock(RaidSwapDB.locked)
end)

-- ---------------------------------------------------------------------------
-- Bloodlust / Heroism watcher -- lights an armed row's Swap button (SetRowGlow)
-- ---------------------------------------------------------------------------

local LUST_IDS   = { [2825] = true, [32182] = true }       -- Bloodlust, Heroism
local LUST_NAMES = { ["bloodlust"] = true, ["heroism"] = true }

-- Auto-swap-back: after a Swap, when one of the row's players pops Lust, wait a
-- beat (so the buff lands) and swap that pair back to their original groups.
local autoBackQueue = {}
local autoBackTimer = CreateFrame("Frame")
autoBackTimer:Hide()
autoBackTimer:SetScript("OnUpdate", function(self)
    local now = GetTime()
    for i = #autoBackQueue, 1, -1 do
        local t = autoBackQueue[i]
        if now >= t.at then
            table.remove(autoBackQueue, i)
            if CanManage() then
                local ia = FindRaidIndex(t.na)
                local ib = FindRaidIndex(t.nb)
                if ia and ib and ia ~= ib then
                    SwapPlayers(ia, ib)
                    SetStatus("Auto-swapped " .. t.na .. " / " .. t.nb .. " back.", false)
                end
            end
            -- stop the Lust blink once the pair has been sent back
            if t.row then
                SetRowGlow(t.row, false)
                SetBoxGlow(t.row.a, false)
                SetBoxGlow(t.row.b, false)
            end
        end
    end
    if #autoBackQueue == 0 then self:Hide() end
end)

local function ScheduleSwapBack(row, na, nb)
    autoBackQueue[#autoBackQueue + 1] = { at = GetTime() + 0.7, row = row, na = na, nb = nb }
    autoBackTimer:Show()
end

local function HandleCombatLog(...)
    local sub = select(2, ...)
    if sub ~= "SPELL_CAST_SUCCESS" and sub ~= "SPELL_AURA_APPLIED" then return end

    local sourceName = select(4, ...)
    if not sourceName then return end

    -- 8 base args, then the spell payload (spellId, spellName, ...). Scan the
    -- payload by value instead of a fixed slot, so a shifted arg layout on this
    -- patched client still matches.
    local isLust = false
    for i = 9, select("#", ...) do
        local v = select(i, ...)
        if (type(v) == "number" and LUST_IDS[v])
            or (type(v) == "string" and LUST_NAMES[v:lower()]) then
            isLust = true
            break
        end
    end
    if not isLust then return end

    local sn = sourceName:lower()
    local dash = sn:find("-", 1, true)            -- drop "-Realm" if present
    if dash then sn = sn:sub(1, dash - 1) end

    if PSdebug then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00PSdbg|r lust " .. tostring(sub) ..
            " src=[" .. tostring(sourceName) .. "] -> [" .. sn .. "]")
    end

    -- Only a row that was actually swapped reacts to Lust. row.autoBack is armed
    -- solely by pressing Swap / Swap All, so a row merely filled with names is
    -- ignored -- its players popping Lust during a normal fight does nothing.
    -- Match strictly against the players captured at swap time (row.pair). Press
    -- Swap All and the pairs come back one at a time, each when its own player
    -- actually lusts.
    for _, row in ipairs(rows) do
        if row.autoBack and row.pair then
            local hitA = NormName(row.pair[1]) == sn
            local hitB = NormName(row.pair[2]) == sn
            if hitA then SetBoxGlow(row.a, true) end
            if hitB then SetBoxGlow(row.b, true) end
            if hitA or hitB then
                SetRowGlow(row, true)
                ScheduleSwapBack(row, row.pair[1], row.pair[2])
                row.autoBack = false
            end
        end
    end
end

local clog = CreateFrame("Frame")
clog:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
clog:SetScript("OnEvent", function(self, event, ...)
    if not moonwell then return end
    if dumpNext then
        local sub = select(2, ...)
        if sub == "SPELL_CAST_SUCCESS" or sub == "SPELL_AURA_APPLIED" then
            dumpNext = false
            local parts = {}
            for i = 1, select("#", ...) do
                parts[i] = i .. ":" .. tostring(select(i, ...))
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00PSdump|r " .. table.concat(parts, "  "))
        end
    end
    HandleCombatLog(...)
end)

-- ---------------------------------------------------------------------------
-- Slash command
-- ---------------------------------------------------------------------------

local function Toggle()
    if frame:IsShown() then
        frame:Hide()
    else
        if GetNumRaidMembers() == 0 then
            DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaid Swap:|r you are not in a raid.")
            return
        end
        SetStatus("")
        frame:Show()
    end
end

SLASH_RAIDSWAP1 = "/rswap"
SLASH_RAIDSWAP2 = "/rs"
SlashCmdList["RAIDSWAP"] = function(msg)
    if not moonwell then
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaid Swap:|r works only on Moonwell servers.")
        return
    end
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "test" then
        if rows[1] then SetRowGlow(rows[1], true); SetBoxGlow(rows[1].a, true) end
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaidSwap:|r forced glow on row 1")
    elseif msg == "debug" then
        PSdebug = not PSdebug
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaidSwap:|r debug " .. (PSdebug and "ON" or "OFF"))
    elseif msg == "dump" then
        dumpNext = true
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffRaidSwap:|r cast a spell -- will print its raw combat-log args")
    else
        Toggle()
    end
end

-- ---------------------------------------------------------------------------
-- Minimap button
-- ---------------------------------------------------------------------------

local mmButton = CreateFrame("Button", "RaidSwapMinimapButton", Minimap)
mmButton:SetWidth(31)
mmButton:SetHeight(31)
mmButton:SetFrameStrata("MEDIUM")
mmButton:SetFrameLevel(8)
mmButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mmButton:RegisterForDrag("LeftButton")
mmButton:Hide()   -- shown by the Moonwell gate
mmButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local mmOverlay = mmButton:CreateTexture(nil, "OVERLAY")
mmOverlay:SetWidth(53)
mmOverlay:SetHeight(53)
mmOverlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmOverlay:SetPoint("TOPLEFT")

local mmIcon = mmButton:CreateTexture(nil, "BACKGROUND")
mmIcon:SetWidth(20)
mmIcon:SetHeight(20)
mmIcon:SetTexture("Interface\\Icons\\INV_Misc_GroupLooking")
mmIcon:SetPoint("CENTER", 0, 1)

local function UpdateMinimapPosition()
    local angle = math.rad((RaidSwapDB and RaidSwapDB.mmAngle) or 200)
    mmButton:ClearAllPoints()
    mmButton:SetPoint("CENTER", Minimap, "CENTER",
                      80 * math.cos(angle), 80 * math.sin(angle))
end

mmButton:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local scale = Minimap:GetEffectiveScale()
        local cx, cy = GetCursorPosition()
        cx, cy = cx / scale, cy / scale
        if RaidSwapDB then
            RaidSwapDB.mmAngle = math.deg(math.atan2(cy - my, cx - mx))
        end
        UpdateMinimapPosition()
    end)
end)
mmButton:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)

mmButton:SetScript("OnClick", function() Toggle() end)

mmButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Raid Swap")
    GameTooltip:AddLine("Click to open. Drag to reposition.", 1, 1, 1)
    GameTooltip:Show()
end)
mmButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

mmButton:RegisterEvent("PLAYER_LOGIN")
mmButton:SetScript("OnEvent", function()
    if not RaidSwapDB then RaidSwapDB = {} end
    if not RaidSwapDB.mmAngle then RaidSwapDB.mmAngle = 200 end
    UpdateMinimapPosition()
end)

MoonwellGate_Watch("RaidSwapMoonwell", function()
    moonwell = true
    mmButton:Show()
end)
