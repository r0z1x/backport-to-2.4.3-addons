-- Raid Swap
-- Define pairs of raid members; each pair has its own Swap button that swaps
-- just those two between their subgroups. Press it again and they swap back.
--   * Each row is one pair: [ name ] <-> [ name ] [Swap].
--   * "+ Add pair" / "- Remove pair" change how many pairs you have.
--   * A pair swapped with a button goes back by itself when the shaman it brought
--     in has cast Bloodlust / Heroism. Nobody else is moved without a click.
--   * "Swap All" swaps a pair only when the shaman it brings in has Bloodlust /
--     Heroism ready. The left name is the one who starts in the group, the right
--     name the one who replaces him. A pair's own Swap button always swaps.
--   * Pairs sharing a player take turns: the first goes, the next one waits until
--     the shaman of the first has used his Bloodlust.
--   * Click a name box to pick a raid member; a green name = Bloodlust ready.
-- Pairs are remembered per character. Open with /rswap (or /rs), or click the
-- minimap button. Swapping requires raid leader or assistant.

local ROW_TOP = 32    -- y offset of the first pair row (from frame top)
local ROW_H   = 24    -- height of one pair row
local BOX_W   = 118

local rows = {}       -- rows[i] = { frame, a, b, swap, glow, armed, pair }

local UpdateBox       -- forward declaration: colours of a name box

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
    UpdateBox(box)
    if AnyGlowing() then glowPulse:Show() else glowPulse:Hide() end
end

local PSdebug  = false   -- /ps debug : print Lust casts caught from the combat log
local dumpNext = false   -- /ps dump  : print the next spell event's raw args

-- Lowercase for UTF-8 names, Latin and Russian. Not string.lower: by the system locale
-- it either leaves Cyrillic alone or breaks its bytes.
local function Lower(s)
    s = s:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end)
    return (s:gsub("\208([\129\144-\175])", function(c)
        local b = c:byte()
        if b == 129 then return "\209\145" end
        if b < 160 then return "\208" .. string.char(b + 32) end
        return "\209" .. string.char(b - 32)
    end))
end

-- Normalize a name for comparison: lowercase + drop "-Realm" + trim spaces.
local function NormName(s)
    if not s or s == "" then return nil end
    s = Lower(s):gsub("^%s+", ""):gsub("%s+$", "")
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
    else
        box:EnableMouse(true)
        box:EnableKeyboard(true)
    end
    box.locked = locked and true or false
    UpdateBox(box)
end

-- Find a raid roster index by name (exact case-insensitive, else unique prefix).
local function FindRaidIndex(query)
    if not query or query == "" then return nil end
    query = Lower(query)

    local prefix, prefixCount
    for i = 1, GetNumRaidMembers() do
        local name = GetRaidRosterInfo(i)
        if name then
            local lname = Lower(name)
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
--    and the stock client blocks them under combat lockdown, so the packet never
--    leaves. The Moonwell WoW.exe lifts that block, so the native call is tried
--    first. On a stock client the request is forwarded over the addon channel
--    (which is not protected) for the server to do. Wire: "MWPS\tNameA\tNameB".
local ADDON_PREFIX = "MWPS"

local nativeBlocked = false                -- this client refused the native swap in combat
local blockWatch = CreateFrame("Frame")
blockWatch:SetScript("OnEvent", function(self) self.hit = true end)

local function SwapPlayers(ia, ib)
    local nameA, _, sgA = GetRaidRosterInfo(ia)
    local nameB, _, sgB = GetRaidRosterInfo(ib)
    if not sgA or not sgB then return false, "player left the raid" end
    if sgA == sgB then return false, "already in the same group" end

    if not InCombatLockdown() then
        SwapRaidSubgroup(ia, ib)
    elseif nativeBlocked then
        SendAddonMessage(ADDON_PREFIX, nameA .. "\t" .. nameB, "RAID")
    else
        -- The Moonwell WoW.exe lets the native swap through in combat.
        -- A stock client answers ADDON_ACTION_BLOCKED inside the call: then, and for the
        -- rest of the session, the request goes to the server instead.
        blockWatch.hit = false
        blockWatch:RegisterEvent("ADDON_ACTION_BLOCKED")
        blockWatch:RegisterEvent("ADDON_ACTION_FORBIDDEN")
        SwapRaidSubgroup(ia, ib)
        blockWatch:UnregisterAllEvents()
        if blockWatch.hit then
            nativeBlocked = true
            SendAddonMessage(ADDON_PREFIX, nameA .. "\t" .. nameB, "RAID")
        end
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------

local frame = CreateFrame("Frame", "RaidSwapFrame", UIParent)
frame:Hide()
frame:SetWidth(368)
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

-- When each shaman cast Bloodlust/Heroism: RaidSwapDB.lust[name] = time(). Kept
-- in the saved variables, so a /reload in the fight does not forget it. The server
-- gives every cooldown back on a raid boss kill or wipe: ForgetLusts (see below).
local LUST_COOLDOWN = 10 * 60

local function LustLeft(name)
    local at = RaidSwapDB and RaidSwapDB.lust and RaidSwapDB.lust[NormName(name)]
    local left = at and (at + LUST_COOLDOWN - time()) or 0
    return left > 0 and left or nil
end

local function ForgetLusts()
    if RaidSwapDB then RaidSwapDB.lust = {} end
end

local function TimeText(sec)
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function IsShaman(index)
    local _, _, _, _, _, class = GetRaidRosterInfo(index)
    return class == "SHAMAN"
end

-- Why this shaman can't give Bloodlust/Heroism now, or nil when he can.
local function NoLustReason(index)
    local name, _, _, _, _, _, _, online, isDead = GetRaidRosterInfo(index)
    if not online then return name .. " is offline" end
    if isDead or UnitIsDeadOrGhost("raid" .. index) then return name .. " is dead" end
    local left = LustLeft(name)
    if left then return name .. " has no Lust (" .. TimeText(left) .. ")" end
end

local function LustReady(index)
    return IsShaman(index) and not NoLustReason(index)
end

-- A seat is the place of a row's left player: RaidSwapDB.seats[left name] =
-- { sg = its group, who = the one who replaced him there, at = time() }. Rows with
-- the same left player share the seat. It counts only while the roster agrees, so a
-- pair moved back by hand is simply not swapped.
local SEAT_MAX_AGE = 4 * 3600   -- a swap of an older raid says nothing about this one

local function SeatOccupant(ia)
    local nameA, _, sgA = GetRaidRosterInfo(ia)
    local seat = RaidSwapDB.seats and RaidSwapDB.seats[NormName(nameA)]
    if seat and time() - seat.at <= SEAT_MAX_AGE and sgA ~= seat.sg then
        local i, name = FindRaidIndex(seat.who)
        if i and name == seat.who then
            local _, _, sg = GetRaidRosterInfo(i)
            if sg == seat.sg then return i end
        end
    end
    return ia
end

-- Who stands in the seat of the row now, and who would replace him.
local function InsideIncoming(ia, ib)
    local inside = SeatOccupant(ia)
    if inside == ib then return ib, ia end
    return inside, ib
end

-- Swaps asked for and not yet seen in the roster. The result is reported only from
-- the roster: the server may refuse, and in combat the client can't send the swap.
local pending = {}
local ANSWER_TIME = 3    -- no change after this long = not done
local LATE_TIME   = 15   -- a change this late is still taken as the answer

-- What the last click has done so far, and what it left out (for the status line).
local clickDone, clickNote = {}, nil

local function IsPending(...)
    for _, p in ipairs(pending) do
        if not p.failed then
            for i = 1, select("#", ...) do
                local name = select(i, ...)
                if name == p.inside or name == p.incoming then return true end
            end
        end
    end
    return false
end

local pendingTimer = CreateFrame("Frame")
pendingTimer:Hide()

local function RequestSwap(row, ia, ib)
    local inside, incoming = InsideIncoming(ia, ib)
    local insideName, _, insideGroup = GetRaidRosterInfo(inside)
    local incomingName, _, incomingGroup = GetRaidRosterInfo(incoming)

    local ok, err = SwapPlayers(inside, incoming)
    if not ok then return false, err end

    -- an older unanswered request about these players is void now
    for i = #pending, 1, -1 do
        local p = pending[i]
        if p.inside == insideName or p.inside == incomingName
            or p.incoming == insideName or p.incoming == incomingName then
            table.remove(pending, i)
        end
    end
    table.insert(pending, {
        row = row, nameA = (GetRaidRosterInfo(ia)), nameB = (GetRaidRosterInfo(ib)),
        inside = insideName, insideGroup = insideGroup,
        incoming = incomingName, incomingGroup = incomingGroup,
        at = GetTime(), combat = InCombatLockdown(),
    })
    pendingTimer:Show()
    return true
end

local function GroupOf(name)
    for i = 1, GetNumRaidMembers() do
        local n, _, sg = GetRaidRosterInfo(i)
        if n == name then return sg end
    end
end

local function SwapDone(p)
    local key = NormName(p.nameA)
    RaidSwapDB.seats = RaidSwapDB.seats or {}
    if p.incoming == p.nameA then
        RaidSwapDB.seats[key] = nil       -- the left player is back
    else
        RaidSwapDB.seats[key] = { sg = p.insideGroup, who = p.incoming, at = time() }
    end
    local row = p.row
    SetRowGlow(row, false)                -- clear any prior Lust glow on this row
    SetBoxGlow(row.a, false)
    SetBoxGlow(row.b, false)
    row.armed = true                      -- light the row when one of them lusts
    row.pair = { p.nameA, p.nameB }
    table.insert(clickDone, p.incoming .. " -> group " .. p.insideGroup)
end

local function CheckPending()
    local now = GetTime()
    local done, failed = false, {}
    for i = #pending, 1, -1 do
        local p = pending[i]
        if GroupOf(p.incoming) == p.insideGroup and GroupOf(p.inside) == p.incomingGroup then
            table.remove(pending, i)
            SwapDone(p)
            done = true
        elseif not p.failed and now - p.at > ANSWER_TIME then
            p.failed = true
            table.insert(failed, 1, p.inside .. " <-> " .. p.incoming ..
                (p.combat and " (in combat)" or ""))
        elseif now - p.at > LATE_TIME then
            table.remove(pending, i)
        end
    end
    if #failed > 0 then
        SetStatus("NOT swapped: " .. table.concat(failed, ", "), true)
    elseif done then
        SetStatus("Done: " .. table.concat(clickDone, ", ") ..
            (clickNote and ("; " .. clickNote) or ""), false)
    end
    if #pending == 0 then pendingTimer:Hide() end
end

pendingTimer:SetScript("OnUpdate", function(self, elapsed)
    self.t = (self.t or 0) + elapsed
    if self.t >= 0.2 then
        self.t = 0
        CheckPending()
    end
end)

-- Roster indexes of the row's two names, or nil and what is wrong with them.
local function FindPair(row)
    local na, nb = row.a:GetText(), row.b:GetText()
    if na == "" or nb == "" then return nil, "enter both names" end
    local ia, _, amba = FindRaidIndex(na)
    if not ia then return nil, "'" .. na .. (amba and "' is ambiguous" or "' not found") end
    local ib, _, ambb = FindRaidIndex(nb)
    if not ib then return nil, "'" .. nb .. (ambb and "' is ambiguous" or "' not found") end
    if ia == ib then return nil, "same player twice" end
    return ia, ib
end

-- The row's own button: always swaps, Bloodlust or not.
local function SwapRow(row)
    if not CanManage() then
        SetStatus("You must be raid leader or assistant.", true)
        return
    end
    local ia, ib = FindPair(row)
    if not ia then
        SetStatus(ib, true)
        return
    end
    local inside, incoming = InsideIncoming(ia, ib)
    local insideName, incomingName = GetRaidRosterInfo(inside), GetRaidRosterInfo(incoming)
    if IsPending(insideName, incomingName) then
        SetStatus("Wait for the last swap to finish.", true)
        return
    end
    clickDone, clickNote = {}, nil
    local ok, err = RequestSwap(row, ia, ib)
    if ok then
        SetStatus("Swapping " .. insideName .. " <-> " .. incomingName .. " ...", false)
    else
        SetStatus(err, true)
    end
end

-- True when a swap has put this player in the place of some row's left player.
local function InSeat(name)
    for _, seat in pairs(RaidSwapDB.seats or {}) do
        if seat.who == name and time() - seat.at <= SEAT_MAX_AGE and GroupOf(name) == seat.sg then
            return true
        end
    end
    return false
end

-- Why Swap All must leave this pair alone, or nil when it is to be swapped.
-- "shared": the row has a player of another row.
local function SkipReason(ia, ib, shared)
    local inside, incoming = InsideIncoming(ia, ib)
    local insideName, incomingName = GetRaidRosterInfo(inside), GetRaidRosterInfo(incoming)

    -- the row before brought him in: wait until he has used his Bloodlust
    if shared and (inside ~= ia or InSeat(insideName)) and LustReady(inside) then
        return insideName .. " still has Lust"
    end
    if IsShaman(incoming) then
        local reason = NoLustReason(incoming)
        if reason then return reason end
        if shared and incoming ~= ia and InSeat(incomingName) then
            return incomingName .. " still has Lust for another pair"
        end
    elseif LustReady(inside) then
        return insideName .. " still has Lust"
    end
end

-- Swap every filled pair whose incoming shaman has Bloodlust/Heroism ready. A player
-- is moved once per click: of the pairs sharing him the first that can go goes, the
-- others wait for the next click. A pair bringing a Bloodlust goes before a pair that
-- only returns its left player.
local function SwapAll()
    if not CanManage() then
        SetStatus("You must be raid leader or assistant.", true)
        return
    end

    local list, uses, firstError, skipped = {}, {}, nil, nil
    for i, row in ipairs(rows) do
        if row.a:GetText() ~= "" or row.b:GetText() ~= "" then
            local ia, ib = FindPair(row)
            if ia then
                table.insert(list, { i = i, row = row, ia = ia, ib = ib })
                uses[ia] = (uses[ia] or 0) + 1
                uses[ib] = (uses[ib] or 0) + 1
            else
                firstError = firstError or ("row " .. i .. ": " .. ib)
            end
        end
    end

    -- decided before anything is sent, so every pair sees the same roster
    local plan = { {}, {} }
    for _, p in ipairs(list) do
        p.inside, p.incoming = InsideIncoming(p.ia, p.ib)
        local reason = SkipReason(p.ia, p.ib, uses[p.ia] > 1 or uses[p.ib] > 1)
        if reason then
            skipped = skipped or reason
        else
            table.insert(plan[LustReady(p.incoming) and 1 or 2], p)
        end
    end

    local done, moved = 0, {}
    for _, part in ipairs(plan) do
        for _, p in ipairs(part) do
            if moved[p.ia] or moved[p.ib] or moved[p.inside] then
                skipped = "row " .. p.i .. " waits its turn"
            elseif IsPending((GetRaidRosterInfo(p.inside)), (GetRaidRosterInfo(p.incoming))) then
                skipped = skipped or "wait for the last swap"
            else
                if done == 0 then clickDone = {} end
                local ok, err = RequestSwap(p.row, p.ia, p.ib)
                if ok then
                    done = done + 1
                    moved[p.ia], moved[p.ib], moved[p.inside] = true, true, true
                else
                    firstError = firstError or ("row " .. p.i .. ": " .. err)
                end
            end
        end
    end

    local note = firstError or skipped
    if done > 0 then
        clickNote = note
        SetStatus("Swapping " .. done .. " pair" .. (done > 1 and "s" or "") ..
            (note and ("; " .. note) or " ..."), firstError ~= nil)
    else
        SetStatus(note or "Fill in at least one pair.", true)
    end
end

-- ---------------------------------------------------------------------------
-- Bloodlust bookkeeping, shared between the raid members who run this addon
-- ---------------------------------------------------------------------------

-- "L:name:age" - this shaman cast Bloodlust age seconds ago; "R" - tell me yours.
local SYNC_PREFIX = "MWRSL"

-- The caster of a lust seen here or by another addon user.
local function LustSeen(name, age, fromSync)
    local key = NormName(name)
    if not key or not RaidSwapDB then return end
    RaidSwapDB.lust = RaidSwapDB.lust or {}
    local at, known = time() - age, RaidSwapDB.lust[key]
    if known and at < known + 30 then return end      -- the same cast again
    RaidSwapDB.lust[key] = at

    if not fromSync and GetNumRaidMembers() > 0 and FindRaidIndex(key) then
        SendAddonMessage(SYNC_PREFIX, "L:" .. name .. ":" .. age, "RAID")
    end
    if age > 10 then return end

    -- Only a row that was swapped with a button lights up, matched against the
    -- players of that moment (row.pair).
    for _, row in ipairs(rows) do
        if row.armed and row.pair then
            local hitA = NormName(row.pair[1]) == key
            local hitB = NormName(row.pair[2]) == key
            if hitA then SetBoxGlow(row.a, true) end
            if hitB then SetBoxGlow(row.b, true) end
            if hitA or hitB then
                SetRowGlow(row, true)
                row.armed = false
            end
        end
    end

    -- A pair swapped with a button goes back by itself once the shaman it brought in
    -- has cast his Bloodlust: the row where he is the right name and now stands in
    -- the place of the left one. Seats are made only by button swaps (SwapDone).
    if not CanManage() then return end
    for _, row in ipairs(rows) do
        local ia, ib = FindPair(row)
        if ia and SeatOccupant(ia) == ib and NormName((GetRaidRosterInfo(ib))) == key then
            local nameA, nameB = GetRaidRosterInfo(ia), GetRaidRosterInfo(ib)
            if not IsPending(nameA, nameB) then
                clickDone, clickNote = {}, nil
                if RequestSwap(row, ia, ib) then
                    SetStatus("Lust cast: " .. nameA .. " goes back for " .. nameB .. " ...", false)
                end
            end
            break
        end
    end
end

local lastReply = -60
local function OnSync(msg, sender)
    if sender == UnitName("player") then return end
    if msg == "R" then
        if GetTime() - lastReply < 10 then return end
        lastReply = GetTime()
        for i = 1, GetNumRaidMembers() do
            local name = GetRaidRosterInfo(i)
            local left = name and LustLeft(name)
            if left then
                SendAddonMessage(SYNC_PREFIX, "L:" .. name .. ":" .. (LUST_COOLDOWN - left), "RAID")
            end
        end
        return
    end
    local name, age = msg:match("^L:([^:]+):(%d+)$")
    age = tonumber(age)
    if not name or age >= LUST_COOLDOWN then return end
    local i, full = FindRaidIndex(name)
    if i and full == name and IsShaman(i) then LustSeen(name, age, true) end
end

-- The server (GBKMgr::StopCombat) gives everyone's cooldowns back at every end of a
-- raid boss fight, kill or wipe. It says so with the addon whisper "MWENC E/..." and
-- with a system line (no line for a very short wipe).
local FIGHT_END_LINES = { " defeated in ", ": wipe after ", ": победа за ", ": вайп через " }

local inRaid = false
local watch = CreateFrame("Frame")
watch:RegisterEvent("RAID_ROSTER_UPDATE")
watch:RegisterEvent("CHAT_MSG_ADDON")
watch:RegisterEvent("CHAT_MSG_SYSTEM")
watch:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
    if not moonwell then return end
    if not RaidSwapDB then return end
    if event == "CHAT_MSG_ADDON" then
        if arg1 == "MWENC" and arg3 == "WHISPER" and arg2 and arg2:sub(1, 2) == "E/" then
            ForgetLusts()
        elseif arg1 == SYNC_PREFIX and arg3 == "RAID" and arg2 then
            OnSync(arg2, arg4)
        end
    elseif event == "CHAT_MSG_SYSTEM" then
        local msg = (arg1 or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        for _, line in ipairs(FIGHT_END_LINES) do
            if msg:find(line, 1, true) then ForgetLusts() end
        end
    elseif GetNumRaidMembers() == 0 then   -- left the raid: nothing to light up
        inRaid = false
        pending = {}
        for _, row in ipairs(rows) do
            row.armed, row.pair = nil, nil
            SetRowGlow(row, false)
            SetBoxGlow(row.a, false)
            SetBoxGlow(row.b, false)
        end
    else
        if not inRaid then                 -- joined, logged in or reloaded
            inRaid = true
            SendAddonMessage(SYNC_PREFIX, "R", "RAID")
        end
        CheckPending()
    end
end)

-- ---------------------------------------------------------------------------
-- Name box colours: green = Bloodlust ready, red + timer = spent
-- ---------------------------------------------------------------------------

function UpdateBox(box)
    local index = GetNumRaidMembers() > 0 and FindRaidIndex(box:GetText())
    local shaman = index and IsShaman(index)
    local left, ready
    if shaman then
        left = LustLeft((GetRaidRosterInfo(index)))
        ready = not NoLustReason(index)
    end

    if shaman then box.icon:Show() else box.icon:Hide() end
    box.icon:SetDesaturated(not ready)
    box.timer:SetText(left and TimeText(left) or "")

    if ready then
        box:SetTextColor(0.2, 1, 0.2)
    elseif left then
        box:SetTextColor(1, 0.4, 0.4)
    elseif shaman or box.locked then
        box:SetTextColor(0.6, 0.6, 0.6)    -- dead or offline shaman, or locked
    else
        box:SetTextColor(1, 1, 1)
    end

    if box.glowing then
        box:SetBackdropBorderColor(1, 0.82, 0.1, 1)     -- gold edge under the glow
    elseif ready then
        box:SetBackdropBorderColor(0.1, 1, 0.1, 1)
    else
        box:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
end

local refresher = CreateFrame("Frame", nil, frame)   -- runs only while the window is open
refresher:SetScript("OnUpdate", function(self, elapsed)
    self.t = (self.t or 0) + elapsed
    if self.t < 0.3 then return end
    self.t = 0
    for _, row in ipairs(rows) do
        UpdateBox(row.a)
        UpdateBox(row.b)
    end
end)

-- ---------------------------------------------------------------------------
-- Player list: opens under a clicked name box, shamans first; typing filters it
-- ---------------------------------------------------------------------------

local PICK_ROWS, PICK_W, PICK_H = 10, 112, 16

local picker = CreateFrame("Frame", nil, frame)
picker:Hide()
picker:SetFrameStrata("FULLSCREEN_DIALOG")
picker:EnableMouse(true)
picker:SetBackdrop({
    bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
picker:SetBackdropColor(0.05, 0.05, 0.05, 1)
picker.buttons = {}

local function PickerButton(i)
    local b = picker.buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, picker)
    b:SetWidth(PICK_W)
    b:SetHeight(PICK_H)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("LEFT", 4, 0)
    b.label:SetJustifyH("LEFT")
    b:SetPoint("TOPLEFT", picker, "TOPLEFT",
        6 + math.floor((i - 1) / PICK_ROWS) * PICK_W, -6 - ((i - 1) % PICK_ROWS) * PICK_H)
    b:SetScript("OnClick", function(self)
        local box = picker.box
        if not box then return end
        box:SetText(self.name)
        box:ClearFocus()                  -- saves the pairs and closes the list
        UpdateBox(box)
    end)
    picker.buttons[i] = b
    return b
end

local function FillPicker()
    local text = picker.box:GetText()
    local filter = text ~= picker.openText and text ~= "" and Lower(text) or nil

    local list = {}
    for i = 1, GetNumRaidMembers() do
        local name, _, sg, _, _, class = GetRaidRosterInfo(i)
        if name and (not filter or Lower(name):find(filter, 1, true) == 1) then
            table.insert(list, { name = name, sg = sg, class = class })
        end
    end
    table.sort(list, function(x, y)
        local sx, sy = x.class == "SHAMAN", y.class == "SHAMAN"
        if sx ~= sy then return sx end
        if x.sg ~= y.sg then return x.sg < y.sg end
        return x.name < y.name
    end)
    if not filter and text ~= "" then
        table.insert(list, { name = "" })
    end

    for i, p in ipairs(list) do
        local b = PickerButton(i)
        b.name = p.name
        if p.name == "" then
            b.label:SetText("|cff999999- clear -|r")
        else
            local c = RAID_CLASS_COLORS[p.class] or { r = 1, g = 1, b = 1 }
            b.label:SetText(string.format("|cff999999%d|r |cff%02x%02x%02x%s|r", p.sg,
                c.r * 255, c.g * 255, c.b * 255, p.name))
        end
        b:Show()
    end
    for i = #list + 1, #picker.buttons do picker.buttons[i]:Hide() end

    if #list == 0 then
        picker:Hide()
        return
    end
    picker:SetWidth(12 + math.ceil(#list / PICK_ROWS) * PICK_W)
    picker:SetHeight(12 + math.min(#list, PICK_ROWS) * PICK_H)
    picker:Show()
end

local function OpenPicker(box)
    picker.box, picker.openText = box, box:GetText()
    picker:ClearAllPoints()
    picker:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -2)
    FillPicker()
end

local function ClosePicker(box)
    if picker.box == box then
        picker.box = nil
        picker:Hide()
    end
end

frame:SetScript("OnMouseDown", function()   -- a click past the list closes it
    if picker.box then picker.box:ClearFocus() end
end)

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
    box:SetTextInsets(20, 32, 0, 0)
    box:SetBackdrop(BOX_BACKDROP)
    box:SetBackdropColor(0.05, 0.05, 0.05, 0.85)
    box:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusGained", OpenPicker)
    box:SetScript("OnEditFocusLost", function(self)
        ClosePicker(self)
        SavePairs()
    end)

    local icon = box:CreateTexture(nil, "OVERLAY")      -- a shaman's Bloodlust
    icon:SetWidth(13)
    icon:SetHeight(13)
    icon:SetPoint("LEFT", 5, 0)
    icon:SetTexture("Interface\\Icons\\Spell_Nature_BloodLust")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:Hide()
    box.icon = icon

    local timer = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    timer:SetPoint("RIGHT", -5, 0)
    box.timer = timer

    box:SetScript("OnTextChanged", function(self)
        if picker.box == self then FillPicker() end
        UpdateBox(self)
    end)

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
    row:SetWidth(348)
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

local function HandleCombatLog(...)
    local sub = select(2, ...)
    if sub ~= "SPELL_CAST_SUCCESS" and sub ~= "SPELL_AURA_APPLIED" then return end

    local sourceName = select(4, ...)
    if not sourceName then return end

    -- 8 base args, then the spell payload (spellId, spellName, ...). Scan the
    -- payload by value instead of a fixed slot, so a shifted arg layout on this
    -- patched client still matches.
    local isLust, lustId = false, nil
    for i = 9, select("#", ...) do
        local v = select(i, ...)
        if (type(v) == "number" and LUST_IDS[v])
            or (type(v) == "string" and LUST_NAMES[v:lower()]) then
            isLust = true
            if type(v) == "number" then lustId = v end
            break
        end
    end
    if not isLust then return end

    if PSdebug then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00PSdbg|r lust " .. tostring(sub) ..
            " src=[" .. tostring(sourceName) .. "] id=" .. tostring(lustId))
    end

    -- by spell id only: other spells share the names
    if lustId then LustSeen(sourceName, 0) end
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
